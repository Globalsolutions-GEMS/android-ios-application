abstract class DiscussionTopicEvent {
  const DiscussionTopicEvent();
}

class LoadForum extends DiscussionTopicEvent {
  const LoadForum();
}

class SelectUnit extends DiscussionTopicEvent {
  const SelectUnit(this.unitId);
  final int unitId;
}

class CreateThread extends DiscussionTopicEvent {
  const CreateThread({
    required this.topicId,
    required this.title,
    required this.message,
  });
  final int topicId;
  final String title;
  final String message;
}
