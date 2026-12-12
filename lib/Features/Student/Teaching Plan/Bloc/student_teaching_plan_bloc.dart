import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:erp_app/api_manager/api_checker.dart';
import 'package:erp_app/api_manager/api_client.dart';
import 'package:erp_app/api_manager/api_endPoints.dart';

import '../model/student_teaching_plan_model.dart';
import 'student_teaching_plan_event.dart';
import 'student_teaching_plan_state.dart';

/// Loads the read-only teaching plan of one subject for the student.
class StudentTeachingPlanBloc
    extends Bloc<StudentTeachingPlanEvent, StudentTeachingPlanState> {
  StudentTeachingPlanBloc({
    required this.subjectId,
    required this.courseId,
    this.academicSessionId,
    ApiClient? apiClient,
  })  : _apiClient = apiClient ?? ApiClient(),
        super(const StudentTeachingPlanInitial()) {
    on<LoadStudentTeachingPlan>(_onLoad);
    on<ClearStudentTeachingPlan>(
      (event, emit) => emit(const StudentTeachingPlanInitial()),
    );
  }

  final int subjectId;
  final int courseId;
  final int? academicSessionId;
  final ApiClient _apiClient;

  // yyyy-MM-dd, same as the web date input
  String _apiDate(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  Future<void> _onLoad(
    LoadStudentTeachingPlan event,
    Emitter<StudentTeachingPlanState> emit,
  ) async {
    emit(const StudentTeachingPlanLoading());
    try {
      final response = await _apiClient.getData(
        ApiEndPoints.studentTeachingPlan(
          subjectId,
          _apiDate(event.from),
          _apiDate(event.to),
        ),
      );
      final error = ApiChecker.checkApi(response);
      if (error != null) {
        emit(StudentTeachingPlanFailed(error));
        return;
      }

      emit(StudentTeachingPlanLoaded(
        StudentTeachingPlan.fromResponse(
          response.body,
          courseId: courseId,
          academicSessionId: academicSessionId,
        ),
      ));
    } catch (error) {
      emit(StudentTeachingPlanFailed('Unable to load teaching plan: $error'));
    }
  }
}