import 'package:flutter/foundation.dart';

@immutable
abstract class BroadcastAttachmentState {
  const BroadcastAttachmentState();
}

class BroadcastAttachmentIdle extends BroadcastAttachmentState {
  const BroadcastAttachmentIdle();
}

class BroadcastAttachmentBusy extends BroadcastAttachmentState {
  const BroadcastAttachmentBusy();
}

class BroadcastAttachmentFailed extends BroadcastAttachmentState {
  const BroadcastAttachmentFailed(this.message);

  final String message;
}