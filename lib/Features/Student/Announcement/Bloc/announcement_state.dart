import 'package:flutter/foundation.dart';

import '../model/announcement_model.dart';

@immutable
abstract class StudentAnnouncementState {
  const StudentAnnouncementState();
}

class StudentAnnouncementLoading extends StudentAnnouncementState {
  const StudentAnnouncementLoading();
}

class StudentAnnouncementLoaded extends StudentAnnouncementState {
  const StudentAnnouncementLoaded(this.items, this.readIds);

  final List<StudentAnnouncement> items;
  final Set<int> readIds;
}

class StudentAnnouncementFailed extends StudentAnnouncementState {
  const StudentAnnouncementFailed(this.message);

  final String message;
}
