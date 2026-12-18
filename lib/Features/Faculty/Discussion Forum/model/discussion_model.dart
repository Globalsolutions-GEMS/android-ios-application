class DiscussionTopic {
  const DiscussionTopic({
    required this.id,
    required this.syllabusTopicId,
    required this.title,
    required this.isClosed,
    required this.academicSession,
  });

  final int id;
  final int syllabusTopicId;
  final String title;
  final bool isClosed;
  final int academicSession;

  factory DiscussionTopic.fromJson(Map<String, dynamic> json) {
    int toInt(dynamic v) => int.tryParse('${v ?? ''}') ?? 0;
    return DiscussionTopic(
      id: toInt(json['id']),
      syllabusTopicId: toInt(json['syllabusTopicId']),
      title: json['title']?.toString().trim() ?? '',
      isClosed: json['isClosed'] == true,
      academicSession: toInt(json['academicSession']),
    );
  }
}
class DiscussionPost {
  const DiscussionPost({
    required this.id,
    required this.message,
    required this.authorName,
    required this.createdById,
    required this.createdAt,
    required this.attachments,
    required this.replies,
    required this.isRoot,
  });

  final int id;
  final String message;
  final String authorName;
  final int createdById;
  final DateTime? createdAt;
  final List<String> attachments;
  final List<DiscussionPost> replies;
  final bool isRoot;

  int get replyCount =>
      replies.fold(0, (sum, r) => sum + 1 + r.replyCount);

  factory DiscussionPost.fromJson(Map<String, dynamic> json) {
    Map<String, dynamic> asMap(dynamic v) =>
        v is Map ? Map<String, dynamic>.from(v) : <String, dynamic>{};
    String fullName(Map<String, dynamic> m) =>
        '${m['firstName'] ?? ''} ${m['surname'] ?? ''}'.trim();

    final by = asMap(json['createdBy']);
    var name = fullName(asMap(json['createdByDetails']));
    if (name.isEmpty) name = fullName(asMap(by['student']));
    if (name.isEmpty) name = by['userName']?.toString().trim() ?? '';

    return DiscussionPost(
      id: int.tryParse('${json['id']}') ?? 0,
      message: json['message']?.toString() ?? '',
      authorName: name.isEmpty ? 'User' : name,
      createdById: int.tryParse('${by['id']}') ?? 0,
      createdAt: DateTime.tryParse('${json['createdAt']}'),
      attachments: (json['attachments'] as List? ?? [])
          .map((e) => e.toString())
          .toList(),
      replies: (json['replies'] as List? ?? [])
          .whereType<Map>()
          .map((e) => DiscussionPost.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      isRoot: json['root'] == true,
    );
  }
}

class MentionStudent {
  const MentionStudent({
    required this.id,
    required this.name,
    required this.email,
  });

  final int id;
  final String name;
  final String email;
}