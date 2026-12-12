import 'package:flutter/foundation.dart';

@immutable
abstract class StudentTeachingPlanEvent {
  const StudentTeachingPlanEvent();
}

/// "Show Teaching Plan" button.
class LoadStudentTeachingPlan extends StudentTeachingPlanEvent {
  const LoadStudentTeachingPlan(this.from, this.to);

  final DateTime from;
  final DateTime to;
}

/// "Cancel" button, or when a date changes.
class ClearStudentTeachingPlan extends StudentTeachingPlanEvent {
  const ClearStudentTeachingPlan();
}