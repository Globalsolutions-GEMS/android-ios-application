import 'dart:io';

abstract class DiscussionThreadEvent {
  const DiscussionThreadEvent();
}

class LoadThread extends DiscussionThreadEvent {
  const LoadThread();
}

/// Silent 3-second refresh.
class RefreshThread extends DiscussionThreadEvent {
  const RefreshThread();
}

class SendReply extends DiscussionThreadEvent {
  const SendReply({
    required this.message,
    required this.files,
    required this.mentionIds,
    this.parentPostId,
  });
  final String message;
  final List<File> files;
  final List<int> mentionIds;
  final int? parentPostId;
}

class DeletePost extends DiscussionThreadEvent {
  const DeletePost(this.postId);
  final int postId;
}

class CloseThread extends DiscussionThreadEvent {
  const CloseThread();
}

class DownloadAttachment extends DiscussionThreadEvent {
  const DownloadAttachment(this.path);
  final String path;
}