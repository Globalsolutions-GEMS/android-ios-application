import 'package:flutter/foundation.dart';

@immutable
abstract class StudentBroadcastAttachmentState {
  const StudentBroadcastAttachmentState();
}

class StudentBroadcastAttachmentIdle extends StudentBroadcastAttachmentState {
  const StudentBroadcastAttachmentIdle();
}

class StudentBroadcastAttachmentBusy extends StudentBroadcastAttachmentState {
  const StudentBroadcastAttachmentBusy();
}

class StudentBroadcastAttachmentFailed extends StudentBroadcastAttachmentState {
  const StudentBroadcastAttachmentFailed(this.message);

  final String message;
}