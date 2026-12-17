import 'package:flutter/foundation.dart';

@immutable
abstract class StudentAnnouncementEvent {
  const StudentAnnouncementEvent();
}

class LoadStudentAnnouncements extends StudentAnnouncementEvent {
  const LoadStudentAnnouncements();
}

class MarkStudentAnnouncementRead extends StudentAnnouncementEvent {
  const MarkStudentAnnouncementRead(this.id);

  final int id;
}
