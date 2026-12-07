import 'package:flutter/foundation.dart';

@immutable
abstract class StudentAttendanceEvent {
  const StudentAttendanceEvent();
}

/// Loads the logged-in student's attendance.
class LoadStudentAttendance extends StudentAttendanceEvent {
  const LoadStudentAttendance();
}