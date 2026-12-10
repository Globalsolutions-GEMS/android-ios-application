import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:erp_app/api_manager/api_checker.dart';
import 'package:erp_app/api_manager/api_client.dart';
import 'package:erp_app/api_manager/api_endPoints.dart';

import '../model/student_subject_model.dart';
import 'student_subjects_event.dart';
import 'student_subjects_state.dart';

/// Loads subjects of the logged-in student (own data only).
class StudentSubjectsBloc
    extends Bloc<StudentSubjectsEvent, StudentSubjectsState> {
  StudentSubjectsBloc({ApiClient? apiClient})
      : _apiClient = apiClient ?? ApiClient(),
        super(const StudentSubjectsInitial()) {
    on<LoadStudentSubjects>(_onLoad);
  }

  final ApiClient _apiClient;

  Future<void> _onLoad(
    LoadStudentSubjects event,
    Emitter<StudentSubjectsState> emit,
  ) async {
    emit(const StudentSubjectsLoading());
    try {
      final preferences = await SharedPreferences.getInstance();
      final studentId = preferences.getInt('student_id');
      final courseId = preferences.getInt('course_id');
      if (studentId == null || courseId == null) {
        emit(const StudentSubjectsFailed(
          'Student details not found. Please login again.',
        ));
        return;
      }
      // Same as web: show subjects only if the student's session
      // matches the institute's current session
      final instituteId = preferences.getInt('institute_id');
      final studentSessionId = preferences.getInt('academic_session_id');
      final configResponse =
          await _apiClient.getData(ApiEndPoints.projectConfiguration);
      final configError = ApiChecker.checkApi(configResponse);
      if (configError != null) {
        emit(StudentSubjectsFailed(configError));
        return;
      }

      int? projectSessionId;
      if (configResponse.body is List) {
        for (final item in configResponse.body as List) {
          if (item is! Map) continue;
          final inst = item['institute'];
          final session = item['sessionId'];
          if (inst is Map &&
              inst['id'] == instituteId &&
              session is Map &&
              session['id'] is num) {
            projectSessionId = (session['id'] as num).toInt();
            break;
          }
        }
      }

      if (projectSessionId != null && projectSessionId != studentSessionId) {
        emit(const StudentSubjectsLoaded([]));
        return;
      }
      final response = await _apiClient.getData(
        ApiEndPoints.studentFinalPreferences(studentId, courseId),
      );
      final error = ApiChecker.checkApi(response);
      if (error != null) {
        emit(StudentSubjectsFailed(error));
        return;
      }

      emit(StudentSubjectsLoaded(StudentSubject.fromResponse(response.body)));
    } catch (error) {
      emit(StudentSubjectsFailed('Unable to load subjects: $error'));
    }
  }
}