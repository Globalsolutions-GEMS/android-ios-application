import 'package:flutter/foundation.dart';

import '../model/student_teaching_plan_model.dart';

@immutable
abstract class StudentTeachingPlanState {
  const StudentTeachingPlanState();
}

class StudentTeachingPlanInitial extends StudentTeachingPlanState {
  const StudentTeachingPlanInitial();
}

class StudentTeachingPlanLoading extends StudentTeachingPlanState {
  const StudentTeachingPlanLoading();
}

class StudentTeachingPlanLoaded extends StudentTeachingPlanState {
  const StudentTeachingPlanLoaded(this.plans);

  final List<StudentTeachingPlan> plans; // empty = nothing in this range
}

class StudentTeachingPlanFailed extends StudentTeachingPlanState {
  const StudentTeachingPlanFailed(this.message);

  final String message;
}