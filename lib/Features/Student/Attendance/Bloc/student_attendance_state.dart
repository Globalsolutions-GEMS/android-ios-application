import 'package:flutter/foundation.dart';

import '../model/student_attendance_model.dart';

@immutable
abstract class StudentAttendanceState {
  const StudentAttendanceState();
}

class StudentAttendanceInitial extends StudentAttendanceState {
  const StudentAttendanceInitial();
}

class StudentAttendanceLoading extends StudentAttendanceState {
  const StudentAttendanceLoading();
}

class StudentAttendanceLoaded extends StudentAttendanceState {
  const StudentAttendanceLoaded(this.data);

  final StudentAttendanceData data;
}

class StudentAttendanceFailed extends StudentAttendanceState {
  const StudentAttendanceFailed(this.message);

  final String message;
}