import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:erp_app/api_manager/api_checker.dart';
import 'package:erp_app/api_manager/api_client.dart';
import 'package:erp_app/api_manager/api_endPoints.dart';

import '../model/student_assignment_model.dart';
import 'student_assignment_list_event.dart';
import 'student_assignment_list_state.dart';

/// Same as web: published + this student + current session.
class StudentAssignmentListBloc
    extends Bloc<StudentAssignmentListEvent, StudentAssignmentListState> {
  StudentAssignmentListBloc({ApiClient? apiClient})
    : _apiClient = apiClient ?? ApiClient(),
      super(const StudentAssignmentListInitial()) {
    on<LoadStudentAssignments>(_onLoad);
  }

  final ApiClient _apiClient;

  Future<void> _onLoad(
    LoadStudentAssignments event,
    Emitter<StudentAssignmentListState> emit,
  ) async {
    emit(const StudentAssignmentListLoading());
    try {
      final preferences = await SharedPreferences.getInstance();
      final studentId = preferences.getInt('student_id');
      final sessionId = preferences.getInt('academic_session_id');
      if (studentId == null) {
        emit(
          const StudentAssignmentListFailed(
            'Student details not found. Please login again.',
          ),
        );
        return;
      }

      final response = await _apiClient.getData(
        ApiEndPoints.assignmentsBySubject(event.subjectId),
      );
      final error = ApiChecker.checkApi(response);
      if (error != null) {
        emit(StudentAssignmentListFailed(error));
        return;
      }

      final raw = response.body is List ? response.body as List : const [];
      var items =
          raw
              .whereType<Map>()
              .map(
                (e) => StudentAssignment.fromJson(Map<String, dynamic>.from(e)),
              )
              .where((a) => a.studentIds.contains(studentId))
              .where(
                (a) => sessionId == null || a.academicSessionId == sessionId,
              )
              .toList();

      // Publish status for each (web does the same)
      final published = await Future.wait(
        items.map((a) async {
          final res = await _apiClient.getData(
            ApiEndPoints.assignmentPublishStatus(a.assignmentId),
          );
          final error = ApiChecker.checkApi(res);
          if (error != null) throw error;
          return res.body == true;
        }),
      );
      items = [
        for (var i = 0; i < items.length; i++)
          if (published[i]) items[i],
      ];

      // Which ones this student already submitted
      final submitted = <int>{};
      await Future.wait(
        items.map((a) async {
          final res = await _apiClient.getData(
            ApiEndPoints.assessmentSubmissions(a.assignmentId),
          );
          final error = ApiChecker.checkApi(res);
          if (error != null) throw error;
          if (res.body is List) {
            // Online submission without a file is incomplete
            final mine = (res.body as List).whereType<Map>().any((s) {
              final files = s['attachments'];
              return s['studentId']?.toString() == studentId.toString() &&
                  (!a.isOnline || (files is List && files.isNotEmpty));
            });
            if (mine) submitted.add(a.assignmentId);
          }
        }),
      );

      emit(StudentAssignmentListLoaded(items, submitted));
    } catch (error) {
      emit(StudentAssignmentListFailed('Unable to load assignments: $error'));
    }
  }
}
