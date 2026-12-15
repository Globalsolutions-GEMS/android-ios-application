import 'package:flutter/foundation.dart';

import '../model/student_attendance_model.dart';

@immutable
abstract class AttendanceSummaryState {
  const AttendanceSummaryState();
}

class AttendanceSummaryInitial extends AttendanceSummaryState {
  const AttendanceSummaryInitial();
}

class AttendanceSummaryLoading extends AttendanceSummaryState {
  const AttendanceSummaryLoading();
}

class AttendanceSummaryLoaded extends AttendanceSummaryState {
  const AttendanceSummaryLoaded(this.subjects);

  final List<SubjectAttendance> subjects;

  // Overall card values
  int get present => subjects.fold(0, (sum, s) => sum + s.present);
  int get total => subjects.fold(0, (sum, s) => sum + s.total);
  double get ratio => total == 0 ? 0 : present / total;
}

class AttendanceSummaryFailed extends AttendanceSummaryState {
  const AttendanceSummaryFailed(this.message);

  final String message;
}