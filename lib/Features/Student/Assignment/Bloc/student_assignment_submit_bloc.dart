import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:erp_app/api_manager/api_checker.dart';
import 'package:erp_app/api_manager/api_client.dart';
import 'package:erp_app/api_manager/api_endPoints.dart';

import 'student_assignment_submit_event.dart';
import 'student_assignment_submit_state.dart';

/// Same as web: create submission, then upload the file.
class StudentAssignmentSubmitBloc
    extends Bloc<StudentAssignmentSubmitEvent, StudentAssignmentSubmitState> {
  StudentAssignmentSubmitBloc({ApiClient? apiClient})
    : _apiClient = apiClient ?? ApiClient(),
      super(const StudentAssignmentSubmitInitial()) {
    on<SubmitStudentAssignment>(_onSubmit);
  }

  final ApiClient _apiClient;

  Future<void> _onSubmit(
    SubmitStudentAssignment event,
    Emitter<StudentAssignmentSubmitState> emit,
  ) async {
    final a = event.assignment;
    if (a.isExpired) {
      emit(
        const StudentAssignmentSubmitFailed(
          'Due date has passed. You cannot submit this assignment.',
        ),
      );
      return;
    }

    emit(const StudentAssignmentSubmitLoading());
    try {
      final preferences = await SharedPreferences.getInstance();
      final studentId = preferences.getInt('student_id');
      if (studentId == null) {
        emit(
          const StudentAssignmentSubmitFailed(
            'Student details not found. Please login again.',
          ),
        );
        return;
      }

      // Step 1: reuse the existing submission (works after app restart)
      final existing = await _apiClient.getData(
        ApiEndPoints.assessmentSubmissions(a.assignmentId),
      );
      final lookupError = ApiChecker.checkApi(existing);
      if (lookupError != null) {
        emit(StudentAssignmentSubmitFailed(lookupError));
        return;
      }
      int? submissionId;
      if (existing.body is List) {
        for (final s in (existing.body as List).whereType<Map>()) {
          if (s['studentId']?.toString() == '$studentId') {
            submissionId = int.tryParse('${s['submissionId']}');
            break;
          }
        }
      }

      // Create only when there is no submission yet
      if (submissionId == null) {
        final created = await _apiClient.postData(
          ApiEndPoints.createSubmission,
          authenticated: true,
          body: {
            'assignmentId': a.assignmentId,
            'studentAdmissionId': studentId,
            'textAnswer': event.answer,
            'subjectTeacherAllotmentId': a.allotmentId,
          },
        );
        final error = ApiChecker.checkApi(created);
        if (error != null) {
          emit(StudentAssignmentSubmitFailed(error));
          return;
        }
        submissionId =
            created.body is num
                ? (created.body as num).toInt()
                : int.tryParse(created.bodyString.trim());
        if (submissionId == null) {
          emit(
            const StudentAssignmentSubmitFailed('Failed to submit assignment.'),
          );
          return;
        }
      }
      // Step 2: upload the file (only when one is chosen)
      if (event.file != null) {
        final uploaded = await _apiClient.uploadFile(
          ApiEndPoints.submissionAttachments(submissionId),
          fileField: 'files',
          file: event.file!,
          fields: event.answer.isEmpty ? null : {'textAnswer': event.answer},
        );
        final uploadError = ApiChecker.checkApi(uploaded);
        if (uploadError != null) {
          emit(const StudentAssignmentSubmitFailed('Failed to upload file'));
          return;
        }
      }

      emit(const StudentAssignmentSubmitLoaded());
    } catch (error) {
      emit(const StudentAssignmentSubmitFailed('Failed to submit assignment.'));
    }
  }
}
