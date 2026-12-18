import 'package:erp_app/Features/Faculty/E-learning Workarea/model/workarea_subject_model.dart';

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
