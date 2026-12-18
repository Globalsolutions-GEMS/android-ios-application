import 'dart:async';
import 'dart:io';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:erp_app/api_manager/api_checker.dart';
import 'package:erp_app/api_manager/api_client.dart';
import 'package:erp_app/api_manager/api_endPoints.dart';
import 'package:erp_app/Features/Faculty/E-learning Workarea/model/workarea_subject_model.dart';

import '../model/discussion_model.dart';
import 'discussion_thread_event.dart';
import 'discussion_thread_state.dart';

class DiscussionThreadBloc
    extends Bloc<DiscussionThreadEvent, DiscussionThreadState> {
  DiscussionThreadBloc({
    required this.subject,
    required DiscussionTopic thread,
    ApiClient? apiClient,
  })  : threadId = thread.id,
        _api = apiClient ?? ApiClient(),
        super(DiscussionThreadState(isClosed: thread.isClosed)) {
    on<LoadThread>(_onLoad);
    on<RefreshThread>(_onRefresh);
    on<SendReply>(_onSend);
    on<DeletePost>(_onDelete);
    on<CloseThread>(_onClose);
    on<DownloadAttachment>(_onDownload);
    _timer = Timer.periodic(
      const Duration(seconds: 3),
      (_) => add(const RefreshThread()),
    );
  }

  final WorkAreaSubject subject;
  final int threadId;
  final ApiClient _api;
  late final Timer _timer;

  @override
  Future<void> close() {
    _timer.cancel();
    return super.close();
  }

  void _note(Emitter<DiscussionThreadState> emit, String message) {
    emit(state.copyWith(notice: message, noticeId: state.noticeId + 1));
  }

  String _clean(Object e) => '$e'.replaceFirst('Exception: ', '');

  Future<List<DiscussionPost>> _fetchPosts() async {
    final response = await _api.getData(ApiEndPoints.discussionPosts(threadId));
    final error = ApiChecker.checkApi(response);
    if (error != null) throw Exception(error);
    final body = response.body;
    if (body is! List) return [];
    return body
        .whereType<Map>()
        .map((e) => DiscussionPost.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<void> _onLoad(
    LoadThread event,
    Emitter<DiscussionThreadState> emit,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getInt('user_id') ??
        int.tryParse(prefs.getString('user_id') ?? '') ??
        0;
    emit(state.copyWith(loading: true, userId: userId));
    try {
      final posts = await _fetchPosts();
      emit(state.copyWith(loading: false, posts: posts));
    } catch (e) {
      emit(state.copyWith(loading: false, error: _clean(e)));
      return;
    }
    try {
      emit(state.copyWith(students: await _fetchStudents()));
    } catch (_) {
      // Mentions are optional; replying still works without them.
    }
  }

  Future<void> _onRefresh(
    RefreshThread event,
    Emitter<DiscussionThreadState> emit,
  ) async {
    if (state.loading || state.sending) return;
    try {
      emit(state.copyWith(posts: await _fetchPosts()));
    } catch (_) {
      // Ignore a failed background refresh.
    }
  }

  // Same filter as the web screen.
  Future<List<MentionStudent>> _fetchStudents() async {
    final response = await _api.getData(ApiEndPoints.preferenceSelectionsAll);
    final error = ApiChecker.checkApi(response);
    if (error != null) throw Exception(error);
    final body = response.body;
    if (body is! List) return [];

    int idOf(dynamic map, String key) {
      final inner = map is Map ? map[key] : null;
      return int.tryParse('${inner is Map ? inner['id'] : ''}') ?? -1;
    }

    final byId = <int, MentionStudent>{};
    for (final item in body.whereType<Map>()) {
      final s = item['student'];
      if (s is! Map) continue;
      final ok = idOf(item, 'subjectDefinition') == subject.subjectId &&
          idOf(s, 'course') == subject.courseId &&
          idOf(s, 'academicSession') == subject.academicSessionId &&
          idOf(s, 'admissionStatus') == 2 &&
          (subject.sectionIds.isEmpty ||
              subject.sectionIds.contains(idOf(s, 'section')));
      final id = int.tryParse('${s['id']}');
      if (!ok || id == null) continue;
      byId[id] = MentionStudent(
        id: id,
        name: '${s['firstName'] ?? ''} ${s['surname'] ?? ''}'.trim(),
        email: s['email']?.toString() ?? '',
      );
    }
    return byId.values.toList();
  }

  Future<void> _onSend(
    SendReply event,
    Emitter<DiscussionThreadState> emit,
  ) async {
    if (state.sending) return;
    if (state.isClosed) {
      _note(emit, 'This discussion is closed. You cannot reply.');
      return;
    }
    emit(state.copyWith(sending: true));
    try {
      final parentId = event.parentPostId ?? state.posts.firstOrNull?.id;
      final response = await _api.sendMultipartFiles(
        ApiEndPoints.discussionPosts(threadId),
        json: {
          'message': event.message,
          'parentPostId': parentId,
          'mentions': event.mentionIds,
        },
        files: event.files,
      );
      final error = ApiChecker.checkApi(response);
      if (error != null) throw Exception(error);
    } catch (e) {
      emit(state.copyWith(sending: false));
      _note(emit, 'Failed to post. ${_clean(e)}');
      return;
    }
    var posts = state.posts;
    try {
      posts = await _fetchPosts();
    } catch (_) {
      // Posted already; the next refresh will show it.
    }
    emit(state.copyWith(
      sending: false,
      posts: posts,
      sentCount: state.sentCount + 1,
    ));
  }

  Future<void> _onDelete(
    DeletePost event,
    Emitter<DiscussionThreadState> emit,
  ) async {
    if (state.isClosed) {
      _note(emit, 'This discussion is closed. You cannot delete messages.');
      return;
    }
    try {
      final response = await _api.deleteData(
        ApiEndPoints.discussionPost(event.postId),
      );
      final error = ApiChecker.checkApi(response);
      if (error != null) throw Exception(error);
      emit(state.copyWith(posts: await _fetchPosts()));
      _note(emit, 'Message deleted.');
    } catch (e) {
      _note(emit, _clean(e));
    }
  }

  Future<void> _onClose(
    CloseThread event,
    Emitter<DiscussionThreadState> emit,
  ) async {
    try {
      final response = await _api.putData(
        ApiEndPoints.closeDiscussion(threadId),
      );
      final error = ApiChecker.checkApi(response);
      if (error != null) throw Exception(error);
      emit(state.copyWith(isClosed: true));
      _note(emit, 'Discussion closed.');
    } catch (e) {
      _note(emit, 'Failed to close discussion. ${_clean(e)}');
    }
  }

  Future<void> _onDownload(
    DownloadAttachment event,
    Emitter<DiscussionThreadState> emit,
  ) async {
    try {
      final name = event.path.split(RegExp(r'[\\/]')).last;
      final bytes = await _api.downloadBytes(
        ApiEndPoints.discussionDownload,
        query: {'fileName': name},
      );
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/$name');
      await file.writeAsBytes(bytes, flush: true);
      emit(state.copyWith(openPath: file.path, openId: state.openId + 1));
    } catch (e) {
      _note(emit, 'Failed to download attachment.');
    }
  }
}