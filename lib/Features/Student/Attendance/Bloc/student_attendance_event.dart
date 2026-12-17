import 'package:flutter/foundation.dart';

@immutable
abstract class StudentAttendanceEvent {
  const StudentAttendanceEvent();
}

/// View button.
/// View button.
class LoadStudentAttendance extends StudentAttendanceEvent {
  const LoadStudentAttendance(this.from, this.to, {this.subjectId});

  final DateTime from;
  final DateTime to;
  final int? subjectId;
}

/// Cancel button.
class ClearStudentAttendance extends StudentAttendanceEvent {
  const ClearStudentAttendance();
}