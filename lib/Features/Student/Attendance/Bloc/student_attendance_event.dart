import 'package:flutter/foundation.dart';

@immutable
abstract class StudentAttendanceEvent {
  const StudentAttendanceEvent();
}

/// View button.
class LoadStudentAttendance extends StudentAttendanceEvent {
  const LoadStudentAttendance(this.from, this.to);

  final DateTime from;
  final DateTime to;
}

/// Cancel button.
class ClearStudentAttendance extends StudentAttendanceEvent {
  const ClearStudentAttendance();
}