import 'package:flutter/foundation.dart';

@immutable
abstract class AttendanceSummaryEvent {
  const AttendanceSummaryEvent();
}

/// Called when the screen opens.
class LoadAttendanceSummary extends AttendanceSummaryEvent {
  const LoadAttendanceSummary();
}