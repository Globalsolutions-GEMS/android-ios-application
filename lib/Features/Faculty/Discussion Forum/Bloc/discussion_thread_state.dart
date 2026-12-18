import '../model/discussion_model.dart';

class DiscussionThreadState {
  const DiscussionThreadState({
    this.loading = true,
    this.error,
    this.posts = const [],
    this.isClosed = false,
    this.sending = false,
    this.students = const [],
    this.userId = 0,
    this.notice,
    this.noticeId = 0,
    this.sentCount = 0,
    this.openPath,
    this.openId = 0,
  });

  final bool loading;
  final String? error;
  final List<DiscussionPost> posts;
  final bool isClosed;
  final bool sending;
  final List<MentionStudent> students;
  final int userId;
  final String? notice; // one-shot message, shown when noticeId changes
  final int noticeId;
  final int sentCount; // changes after a reply is posted
  final String? openPath; // downloaded file, opened when openId changes
  final int openId;

  /// [error] is cleared unless passed again.
  DiscussionThreadState copyWith({
    bool? loading,
    String? error,
    List<DiscussionPost>? posts,
    bool? isClosed,
    bool? sending,
    List<MentionStudent>? students,
    int? userId,
    String? notice,
    int? noticeId,
    int? sentCount,
    String? openPath,
    int? openId,
  }) {
    return DiscussionThreadState(
      loading: loading ?? this.loading,
      error: error,
      posts: posts ?? this.posts,
      isClosed: isClosed ?? this.isClosed,
      sending: sending ?? this.sending,
      students: students ?? this.students,
      userId: userId ?? this.userId,
      notice: notice ?? this.notice,
      noticeId: noticeId ?? this.noticeId,
      sentCount: sentCount ?? this.sentCount,
      openPath: openPath ?? this.openPath,
      openId: openId ?? this.openId,
    );
  }
}