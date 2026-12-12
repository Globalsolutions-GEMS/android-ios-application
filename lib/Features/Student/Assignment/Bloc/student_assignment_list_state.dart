import 'package:flutter/foundation.dart';
import '../model/student_assignment_model.dart';


@immutable
abstract class StudentAssignmentListState {
  const StudentAssignmentListState();
}

class StudentAssignmentListInitial extends StudentAssignmentListState {
  const StudentAssignmentListInitial();
}

class StudentAssignmentListLoading extends StudentAssignmentListState {
  const StudentAssignmentListLoading();
}

class StudentAssignmentListLoaded extends StudentAssignmentListState {
  const StudentAssignmentListLoaded(this.assignments, this.submittedIds);

    final List<StudentAssignment> assignments;
  final Set<int> submittedIds; // assignments already submitted by this student
}

class StudentAssignmentListFailed extends StudentAssignmentListState {
  const StudentAssignmentListFailed(this.message);

  final String message;
}