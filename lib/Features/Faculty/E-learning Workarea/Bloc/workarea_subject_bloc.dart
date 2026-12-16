import 'dart:convert';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:erp_app/api_manager/api_checker.dart';
import 'package:erp_app/api_manager/api_client.dart';
import 'package:erp_app/api_manager/api_endPoints.dart';
import 'package:erp_app/Features/Dashboard/Faculty Dashboard/Model/faculty_dashboard_model.dart';

import '../model/workarea_subject_model.dart';
import 'workarea_subject_event.dart';
import 'workarea_subject_state.dart';

/// Loads the logged-in faculty's subject allotments for the current
/// academic session (GET /allotments/all) and exposes them as
/// [WorkAreaSubject] cards for the workarea subject-selection screen.
class WorkAreaSubjectBloc
    extends Bloc<WorkAreaSubjectEvent, WorkAreaSubjectState> {
  WorkAreaSubjectBloc({ApiClient? apiClient})
    : _apiClient = apiClient ?? ApiClient(),
      super(const WorkAreaSubjectInitial()) {
    on<LoadWorkAreaSubjects>(_onLoadWorkAreaSubjects);
  }

  final ApiClient _apiClient;

  Future<void> _onLoadWorkAreaSubjects(
    LoadWorkAreaSubjects event,
    Emitter<WorkAreaSubjectState> emit,
  ) async {
    emit(const WorkAreaSubjectLoading());
    try {
      final preferences = await SharedPreferences.getInstance();
      final userId =
          preferences.getInt('user_id') ??
          int.tryParse(preferences.getString('user_id') ?? '');
      if (userId == null || userId <= 0) {
        emit(
          const WorkAreaSubjectFailure(
            'User ID not found. Please sign in again.',
          ),
        );
        return;
      }

      // Web first finds the active attendance session config; with none
      // active it shows no subjects at all.
      final activeConfig = await _fetchActiveAttendanceConfig();
      if (activeConfig == null) {
        emit(
          const WorkAreaSubjectsLoaded(
            <WorkAreaSubject>[],
            noActiveSession: true,
          ),
        );
        return;
      }
      final activeAttendanceSessionId = _toInt(
        activeConfig['attendanceSessionId'],
      );
      final activeSessionName = _sessionName(
        activeConfig,
        activeAttendanceSessionId,
      );

      final sessionId = await _resolveSessionId(preferences);
      if (sessionId == null) {
        emit(const WorkAreaSubjectsLoaded(<WorkAreaSubject>[]));
        return;
      }

      final response = await _apiClient.getData(ApiEndPoints.allotmentsAll);
      final error = ApiChecker.checkApi(response);
      if (error != null) {
        emit(WorkAreaSubjectFailure(error));
        return;
      }

      final rawList = _extractList(response.body);

      final allotments =
          rawList
              .whereType<Map>()
              .map(
                (item) =>
                    FacultyAllotment.fromJson(Map<String, dynamic>.from(item)),
              )
              .toList();

      // Matches web: teacherId + academicSessionId + active attendanceSessionId.
      List<WorkAreaSubject> filterBySession(int session) {
        final subjects = <WorkAreaSubject>[];
        for (final allotment in allotments) {
          final keep =
              allotment.teacherId == userId &&
              allotment.academicSessionId == session &&
              allotment.attendanceSessionId == activeAttendanceSessionId;
          if (keep) {
            subjects.add(WorkAreaSubject.fromAllotment(allotment));
          }
        }
        return subjects;
      }

      final subjects = filterBySession(sessionId);

      emit(
        WorkAreaSubjectsLoaded(
          List.unmodifiable(subjects),
          activeSessionName: activeSessionName,
        ),
      );
    } catch (error) {
      emit(WorkAreaSubjectFailure('Unable to load subjects: $error'));
    }
  }

  /// GET /api/attendance-session-config/all -> the config with
  /// `isActive == true`, or null when none is active (or the call fails).
  Future<Map<String, dynamic>?> _fetchActiveAttendanceConfig() async {
    final response = await _apiClient.getData(
      ApiEndPoints.attendanceSessionConfigAll,
    );
    final error = ApiChecker.checkApi(response);
    if (error != null) throw error;
    for (final item in _extractList(response.body)) {
      if (item is Map && item['isActive'] == true) {
        return Map<String, dynamic>.from(item);
      }
    }
    return null;
  }

  String _sessionName(Map<String, dynamic> config, int sessionId) {
    for (final key in const ['attendanceSessionName', 'sessionName', 'name']) {
      final value = config[key]?.toString().trim() ?? '';
      if (value.isNotEmpty) return value;
    }
    return 'Session #$sessionId';
  }

  int _toInt(dynamic value) {
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  /// Same source as web: the academic session configured for the logged-in
  /// institute in GET /project-configuration (`config.institute.id` ==
  /// institute, session in `config.sessionId`). Falls back to the saved
  /// preference, then the active session from GET /academicsession.
  Future<int?> _resolveSessionId(SharedPreferences preferences) async {
    final instituteId = preferences.getInt('institute_id');
    if (instituteId != null) {
      final configResponse = await _apiClient.getData(
        ApiEndPoints.projectConfiguration,
      );
      if (ApiChecker.checkApi(configResponse) == null) {
        for (final item in _extractList(configResponse.body)) {
          if (item is! Map) continue;
          final institute = item['institute'];
          final session = item['sessionId'];
          if (institute is Map &&
              session is Map &&
              _toInt(institute['id']) == instituteId) {
            final configured = _toInt(session['id']);
            if (configured > 0) {
              await preferences.setInt('academic_session_id', configured);
              return configured;
            }
          }
        }
      }
    }

    final saved = preferences.getInt('academic_session_id');
    if (saved != null) return saved;

    final response = await _apiClient.getData(ApiEndPoints.academicSession);
    final error = ApiChecker.checkApi(response);
    if (error != null) return null;

    final sessionId = FacultyDashboardCalculator.currentSessionId(
      response.body,
    );
    if (sessionId != null) {
      await preferences.setInt('academic_session_id', sessionId);
    }
    return sessionId;
  }

  /// Handles JSON strings, lists, and common API envelopes.
  List<dynamic> _extractList(dynamic data) {
    if (data is String) {
      try {
        data = jsonDecode(data);
      } catch (_) {
        return <dynamic>[];
      }
    }
    if (data is List) return data;
    if (data is Map) {
      for (final key in const [
        'data',
        'content',
        'items',
        'result',
        'allotments',
      ]) {
        if (!data.containsKey(key)) continue;
        dynamic value = data[key];
        if (value is String) {
          try {
            value = jsonDecode(value);
          } catch (_) {
            continue;
          }
        }
        if (value is List) return value;
      }
    }
    return <dynamic>[];
  }
}
