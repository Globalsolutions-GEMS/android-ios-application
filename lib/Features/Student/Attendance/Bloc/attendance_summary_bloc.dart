import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:erp_app/api_manager/api_checker.dart';
import 'package:erp_app/api_manager/api_client.dart';
import 'package:erp_app/api_manager/api_endPoints.dart';

import '../../Workspace/model/student_subject_model.dart';
import '../model/student_attendance_model.dart';
import 'attendance_summary_event.dart';
import 'attendance_summary_state.dart';

/// Loads subject-wise attendance of the logged-in student.
class AttendanceSummaryBloc
    extends Bloc<AttendanceSummaryEvent, AttendanceSummaryState> {
  AttendanceSummaryBloc({ApiClient? apiClient})
      : _apiClient = apiClient ?? ApiClient(),
        super(const AttendanceSummaryInitial()) {
    on<LoadAttendanceSummary>(_onLoad);
  }

  final ApiClient _apiClient;

  Future<void> _onLoad(
    LoadAttendanceSummary event,
    Emitter<AttendanceSummaryState> emit,
  ) async {
    emit(const AttendanceSummaryLoading());
    try {
      final preferences = await SharedPreferences.getInstance();
      final studentId = preferences.getInt('student_id');
      final courseId = preferences.getInt('course_id');
      if (studentId == null || courseId == null) {
        emit(const AttendanceSummaryFailed(
          'Student details not found. Please login again.',
        ));
        return;
      }

      // Institute's current session
      final instituteId = preferences.getInt('institute_id');
      int? projectSessionId;
      final config =
          await _apiClient.getData(ApiEndPoints.projectConfiguration);
      if (ApiChecker.checkApi(config) == null && config.body is List) {
        for (final item in config.body as List) {
          if (item['institute']?['id'] == instituteId) {
            projectSessionId = item['sessionId']?['id'];
            break;
          }
        }
      }

      // Assigned subjects
      final subjectResponse = await _apiClient.getData(
        ApiEndPoints.studentFinalPreferences(studentId, courseId),
      );
      final subjectError = ApiChecker.checkApi(subjectResponse);
      if (subjectError != null) {
        emit(AttendanceSummaryFailed(subjectError));
        return;
      }

      // All attendance records
      final response = await _apiClient.getData(
        ApiEndPoints.studentAttendance(studentId),
      );
      final error = ApiChecker.checkApi(response);
      if (error != null) {
        emit(AttendanceSummaryFailed(error));
        return;
      }
      final records =
          response.body is List ? response.body as List : const [];

      emit(AttendanceSummaryLoaded([
        for (final subject
            in StudentSubject.fromResponse(subjectResponse.body))
          SubjectAttendance.fromRecords(
            subject,
            records,
            projectSessionId: projectSessionId,
            studentSessionId: preferences.getInt('academic_session_id'),
            courseId: courseId,
          ),
      ]));
    } catch (error) {
      emit(AttendanceSummaryFailed('Unable to load attendance: $error'));
    }
  }
}