import 'dart:convert';
import 'dart:typed_data';

import 'package:erp_app/Features/Dashboard/Student%20Dashboard/Bloc/student_dashboard_event.dart';
import 'package:erp_app/Features/Dashboard/Student%20Dashboard/Bloc/student_dashboard_state.dart';
import 'package:erp_app/Features/Dashboard/Student%20Dashboard/model/student_dashboard_model.dart';
import 'package:erp_app/Features/Student/Announcement/model/announcement_model.dart';
import 'package:erp_app/api_manager/api_checker.dart';
import 'package:erp_app/api_manager/api_client.dart';
import 'package:erp_app/api_manager/api_endPoints.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Loads all student dashboard data in one go
class StudentDashboardBloc
    extends Bloc<StudentDashboardEvent, StudentDashboardState> {
  StudentDashboardBloc({ApiClient? apiClient})
      : _apiClient = apiClient ?? ApiClient(),
        super(const StudentDashboardInitial()) {
    on<LoadStudentDashboard>(_onLoad);
  }

  final ApiClient _apiClient;

  Future<void> _onLoad(
    LoadStudentDashboard event,
    Emitter<StudentDashboardState> emit,
  ) async {
    emit(const StudentDashboardLoading());
    try {
      final preferences = await SharedPreferences.getInstance();
      final userId = preferences.getInt('user_id');
      final studentId = preferences.getInt('student_id');
      final courseId = preferences.getInt('course_id');
      final sessionId = preferences.getInt('academic_session_id');
      if (userId == null || studentId == null || courseId == null) {
        emit(const StudentDashboardFailed('Please login again.'));
        return;
      }

      // Receipts are shared by standard and other fees
      final receiptsFuture = _loadReceipts(studentId, courseId);

      final (profile, pending, announcements, standardFees, otherFees) =
          await (
        _loadProfile(userId, studentId),
        _loadPendingFees(studentId),
        _loadAnnouncements(studentId, sessionId),
        _loadStandardFees(studentId, courseId, receiptsFuture),
        _loadOtherFees(studentId, courseId, receiptsFuture),
      ).wait;

      if (profile == null &&
          pending == null &&
          announcements == null &&
          standardFees == null &&
          otherFees == null) {
        emit(const StudentDashboardFailed('Unable to load dashboard.'));
        return;
      }

      emit(StudentDashboardLoaded(
        profile: profile,
        pendingFees: pending,
        announcements: announcements,
        standardFees: standardFees,
        otherFees: otherFees,
      ));
    } catch (error) {
      emit(StudentDashboardFailed('Unable to load dashboard: $error'));
    }
  }

  // Some responses come as a JSON string, decode them when needed
  dynamic _decode(dynamic body) {
    if (body is String) {
      try {
        return jsonDecode(body);
      } catch (_) {}
    }
    return body;
  }

  List<FeeReceiptItem> _parseReceipts(Map<String, dynamic>? body, String key) {
    final list = body?[key];
    if (list is! List) return [];
    return list
        .whereType<Map>()
        .map((e) => FeeReceiptItem.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<Map<String, dynamic>?> _loadReceipts(int studentId, int courseId) async {
    try {
      final response = await _apiClient.getData(
        ApiEndPoints.studentDashboardFeeReceipts(studentId, courseId),
      );
      final body = _decode(response.body);
      if (ApiChecker.checkApi(response) != null ||
          body is! Map<String, dynamic>) {
        return null;
      }
      return body;
    } catch (_) {
      return null;
    }
  }

  Future<StudentProfile?> _loadProfile(int userId, int studentId) async {
    try {
      final response =
          await _apiClient.getData(ApiEndPoints.studentDashboardUser(userId));
      if (ApiChecker.checkApi(response) != null ||
          response.body is! Map<String, dynamic>) {
        return null;
      }
      // Photo is optional
      Uint8List? photo;
      try {
        final bytes = await _apiClient.downloadBytes(
          ApiEndPoints.studentDashboardPhoto,
          query: {'studentId': studentId.toString()},
        );
        if (bytes.isNotEmpty) photo = bytes;
      } catch (_) {}
      return StudentProfile.fromJson(
        response.body as Map<String, dynamic>,
        photo: photo,
      );
    } catch (_) {
      return null;
    }
  }

  // courseId is empty here, same as web
  Future<PendingFees?> _loadPendingFees(int studentId) async {
    try {
      final response = await _apiClient
          .getData(ApiEndPoints.studentDashboardOutstanding(studentId));
      final body = response.body;
      if (ApiChecker.checkApi(response) != null ||
          body is! Map<String, dynamic>) {
        return null;
      }
      return PendingFees.fromJson(
        body['studentChart'] as Map<String, dynamic>?,
      );
    } catch (_) {
      return null;
    }
  }

  // Active, already scheduled, current session
  Future<AnnouncementSummary?> _loadAnnouncements(
    int studentId,
    int? sessionId,
  ) async {
    try {
      final response = await _apiClient
          .getData(ApiEndPoints.announcementsForStudent(studentId));
      if (ApiChecker.checkApi(response) != null || response.body is! List) {
        return null;
      }
      final now = DateTime.now();
      final items = (response.body as List)
          .whereType<Map>()
          .map((e) =>
              StudentAnnouncement.fromJson(Map<String, dynamic>.from(e)))
          .where((a) =>
              (sessionId == null || a.academicSessionId == sessionId) &&
              !a.validUntil.isBefore(now) &&
              !(a.scheduleAt?.isAfter(now) ?? false))
          .toList()
        ..sort((a, b) => (b.scheduleAt ?? DateTime(2000))
            .compareTo(a.scheduleAt ?? DateTime(2000)));
      return AnnouncementSummary(
        count: items.length,
        firstTitle: items.isEmpty ? null : items.first.title,
      );
    } catch (_) {
      return null;
    }
  }

  Future<StandardFees?> _loadStandardFees(
    int studentId,
    int courseId,
    Future<Map<String, dynamic>?> receiptsFuture,
  ) async {
    try {
      final response = await _apiClient.getData(
        ApiEndPoints.studentDashboardOutstanding(studentId, courseId),
      );
      if (ApiChecker.checkApi(response) != null ||
          response.body is! Map<String, dynamic>) {
        return null;
      }
      final receipts =
          _parseReceipts(await receiptsFuture, 'admissionReceipts');
      return StandardFees.fromJson(
        response.body as Map<String, dynamic>,
        receipts,
      );
    } catch (_) {
      return null;
    }
  }

  Future<OtherFees?> _loadOtherFees(
    int studentId,
    int courseId,
    Future<Map<String, dynamic>?> receiptsFuture,
  ) async {
    try {
      final (feeResponse, certResponse) = await (
        _apiClient.getData(
          ApiEndPoints.studentDashboardOtherFees(studentId, courseId),
        ),
        _apiClient.getData(
          ApiEndPoints.studentDashboardCertificates(studentId, courseId),
        ),
      ).wait;

      final feesOk = ApiChecker.checkApi(feeResponse) == null;
      final certsOk = ApiChecker.checkApi(certResponse) == null;
      if (!feesOk && !certsOk) return null;

      final feeBody = feesOk ? _decode(feeResponse.body) : null;
      final certBody = certsOk ? _decode(certResponse.body) : null;

      return OtherFees.build(
        feeRows: feeBody is List ? feeBody : const [],
        certificateRows: certBody is List ? certBody : const [],
        receipts: _parseReceipts(await receiptsFuture, 'otherFeeReceipts'),
      );
    } catch (_) {
      return null;
    }
  }
}