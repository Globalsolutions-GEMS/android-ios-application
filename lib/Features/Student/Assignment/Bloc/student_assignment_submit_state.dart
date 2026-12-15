import 'package:flutter/foundation.dart';

@immutable
abstract class StudentAssignmentSubmitState {
  const StudentAssignmentSubmitState();
}

class StudentAssignmentSubmitInitial extends StudentAssignmentSubmitState {
  const StudentAssignmentSubmitInitial();
}

class StudentAssignmentSubmitLoading extends StudentAssignmentSubmitState {
  const StudentAssignmentSubmitLoading();
}

class StudentAssignmentSubmitLoaded extends StudentAssignmentSubmitState {
  const StudentAssignmentSubmitLoaded();
}

class StudentAssignmentSubmitFailed extends StudentAssignmentSubmitState {
  const StudentAssignmentSubmitFailed(this.message);

  final String message;
}