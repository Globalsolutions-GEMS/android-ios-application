import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

      final response = await _apiClient.getData(
        ApiEndPoints.studentAttendance(studentId),
      );
      final error = ApiChecker.checkApi(response);
      if (error != null) {
        emit(StudentAttendanceFailed(error));
        return;
      }

      final list = response.body is List ? response.body as List : const [];
      emit(StudentAttendanceLoaded(StudentAttendanceData.fromJson(list)));
    } catch (error) {
      emit(StudentAttendanceFailed('Unable to load attendance: $error'));
    }
  }
}