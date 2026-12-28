import 'package:flutter/foundation.dart';

@immutable
abstract class BroadcastAttachmentEvent {
  const BroadcastAttachmentEvent();
}

class OpenBroadcastAttachment extends BroadcastAttachmentEvent {
  const OpenBroadcastAttachment({required this.broadcastId, required this.fileName});

  final int broadcastId;
  final String fileName;
}

class ShareBroadcastAttachment extends BroadcastAttachmentEvent {
  const ShareBroadcastAttachment({required this.broadcastId, required this.fileName});

  final int broadcastId;
  final String fileName;
}