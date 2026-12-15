import 'dart:io';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:erp_app/api_manager/api_checker.dart';
import 'package:erp_app/api_manager/api_client.dart';
import 'package:erp_app/api_manager/api_endPoints.dart';

import '../model/announcement_model.dart';
import 'announcement_event.dart';
import 'announcement_state.dart';

class StudentAnnouncementBloc
    extends Bloc<StudentAnnouncementEvent, StudentAnnouncementState> {
  StudentAnnouncementBloc({
    required this.studentId,
    required this.subjectId,
    required this.courseId,
    this.academicSessionId,
    ApiClient? apiClient,
  })  : _apiClient = apiClient ?? ApiClient(),
        super(const StudentAnnouncementLoading()) {
    on<LoadStudentAnnouncements>(_onLoad);
    on<MarkStudentAnnouncementRead>(_onMarkRead);
  }

  final int studentId;
  final int subjectId;
  final int courseId;
  final int? academicSessionId;
  final ApiClient _apiClient;

  String get _readKey => 'readAnnouncements_$studentId';

  Future<void> _onLoad(
    LoadStudentAnnouncements event,
    Emitter<StudentAnnouncementState> emit,
  ) async {
    emit(const StudentAnnouncementLoading());
    try {
      final response = await _apiClient.getData(
        ApiEndPoints.announcementsForStudent(studentId),
      );
      final error = ApiChecker.checkApi(response);
      if (error != null) {
        emit(StudentAnnouncementFailed(error));
        return;
      }

      final body = response.body;
      final now = DateTime.now();
      final items = (body is List ? body : const [])
          .whereType<Map>()
          .map((e) => StudentAnnouncement.fromJson(Map<String, dynamic>.from(e)))
          .where((a) =>
              a.subjectId == subjectId &&
              a.courseId == courseId &&
              a.studentIds.contains(studentId) &&
              (academicSessionId == null ||
                  a.academicSessionId == academicSessionId) &&
              !(a.scheduleAt?.isAfter(now) ?? false) &&
              !a.validUntil.isBefore(now))
          .toList();

      final prefs = await SharedPreferences.getInstance();
      final readIds = (prefs.getStringList(_readKey) ?? const [])
          .map(int.tryParse)
          .whereType<int>()
          .toSet();
      emit(StudentAnnouncementLoaded(items, readIds));
    } catch (error) {
      emit(StudentAnnouncementFailed('Unable to load announcements: $error'));
    }
  }

  Future<void> _onMarkRead(
    MarkStudentAnnouncementRead event,
    Emitter<StudentAnnouncementState> emit,
  ) async {
    final current = state;
    if (current is! StudentAnnouncementLoaded ||
        current.readIds.contains(event.id)) {
      return;
    }
    final readIds = {...current.readIds, event.id};
    emit(StudentAnnouncementLoaded(current.items, readIds));
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_readKey, readIds.map((e) => '$e').toList());
  }

  Future<File> downloadAttachment(String fileName) async {
    final safeName = fileName.split(RegExp(r'[\\/]')).last;
    final bytes = await _apiClient.downloadBytes(
      ApiEndPoints.announcementDownload(safeName),
    );
    final dir = await getTemporaryDirectory();
    return File('${dir.path}/$safeName').writeAsBytes(bytes, flush: true);
  }
}
