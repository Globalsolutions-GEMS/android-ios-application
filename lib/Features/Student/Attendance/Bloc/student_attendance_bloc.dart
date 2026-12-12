import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/foundation.dart';
import 'package:erp_app/api_manager/api_checker.dart';
import 'package:erp_app/api_manager/api_client.dart';
import 'package:erp_app/api_manager/api_endPoints.dart';
import '../model/student_attendance_model.dart';
import 'student_attendance_event.dart';
import 'student_attendance_state.dart';

/// Loads attendance for the logged-in student.
class StudentAttendanceBloc
    extends Bloc<StudentAttendanceEvent, StudentAttendanceState> {
  StudentAttendanceBloc({ApiClient? apiClient})
      : _apiClient = apiClient ?? ApiClient(),
        super(const StudentAttendanceInitial()) {
    on<LoadStudentAttendance>(_onLoad);
    on<ClearStudentAttendance>(
      (event, emit) => emit(const StudentAttendanceInitial()),
    );
    on<ClearStudentAttendance>(
      (event, emit) => emit(const StudentAttendanceInitial()),
    );
  }

  final ApiClient _apiClient;

  Future<void> _onLoad(
    LoadStudentAttendance event,
    Emitter<StudentAttendanceState> emit,
  ) async {
    emit(const StudentAttendanceLoading());
    try {
      final preferences = await SharedPreferences.getInstance();
      final studentId = preferences.getInt('student_id');
      if (studentId == null) {
        emit(const StudentAttendanceFailed(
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

      final response = await _apiClient.getData(
        ApiEndPoints.studentAttendance(studentId),
      );
      final error = ApiChecker.checkApi(response);
      if (error != null) {
        emit(StudentAttendanceFailed(error));
        return;
      }
      var records =
          response.body is List ? response.body as List : const [];

      // Keep only the selected subject
      if (event.subjectId != null) {
        records = records
            .where((r) =>
                r['attendanceSchedule']?['subjectTeacher']?['subject']?['id'] ==
                event.subjectId)
            .toList();
      }

      emit(StudentAttendanceLoaded(StudentAttendanceData.fromJson(
        records,
        from: event.from,
        to: event.to,
        projectSessionId: projectSessionId,
        studentSessionId: preferences.getInt('academic_session_id'),
        courseId: preferences.getInt('course_id'),
      )));
    } catch (error) {
      emit(StudentAttendanceFailed('Unable to load attendance: $error'));
    }
  }
}