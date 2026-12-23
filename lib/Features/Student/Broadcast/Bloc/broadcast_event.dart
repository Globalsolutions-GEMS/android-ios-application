import 'package:flutter/foundation.dart';

@immutable
abstract class StudentBroadcastEvent {
  const StudentBroadcastEvent();
}

class LoadStudentBroadcasts extends StudentBroadcastEvent {
  const LoadStudentBroadcasts();
}