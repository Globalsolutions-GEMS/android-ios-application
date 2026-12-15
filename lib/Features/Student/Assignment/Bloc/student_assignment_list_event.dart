import 'package:flutter/foundation.dart';

@immutable
abstract class StudentAssignmentListEvent {
  const StudentAssignmentListEvent();
}

class LoadStudentAssignments extends StudentAssignmentListEvent {
  const LoadStudentAssignments(this.subjectId);

  final int subjectId;
}