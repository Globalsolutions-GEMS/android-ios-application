import 'package:flutter/foundation.dart';

@immutable
abstract class StudentBroadcastAttachmentEvent {
  const StudentBroadcastAttachmentEvent();
}

class OpenStudentBroadcastAttachment extends StudentBroadcastAttachmentEvent {
  const OpenStudentBroadcastAttachment({
    required this.broadcastId,
    required this.fileName,
  });

  final int broadcastId;
  final String fileName;
}

class ShareStudentBroadcastAttachment extends StudentBroadcastAttachmentEvent {
  const ShareStudentBroadcastAttachment({
    required this.broadcastId,
    required this.fileName,
  });

  final int broadcastId;
  final String fileName;
}