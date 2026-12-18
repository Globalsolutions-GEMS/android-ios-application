import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:erp_app/api_manager/api_checker.dart';
import 'package:erp_app/api_manager/api_client.dart';
import 'package:erp_app/api_manager/api_endPoints.dart';
import 'package:erp_app/Features/Faculty/E-learning Workarea/model/workarea_subject_model.dart';
import 'package:erp_app/Features/Faculty/Syllabus Upload/model/create_syllabus_model.dart';

import '../model/discussion_model.dart';
import 'discussion_topic_event.dart';
import 'discussion_topic_state.dart';

class DiscussionTopicBloc
    extends Bloc<DiscussionTopicEvent, DiscussionTopicState> {
  DiscussionTopicBloc({required this.subject, ApiClient? apiClient})
      : _api = apiClient ?? ApiClient(),
        super(const DiscussionTopicState()) {
    on<LoadForum>(_onLoad);
    on<SelectUnit>(_onSelectUnit);
    on<CreateThread>(_onCreate);
  }

  final WorkAreaSubject subject;
  final ApiClient _api;

  Future<List<Map<String, dynamic>>> _getList(String path) async {
    final response = await _api.getData(path);
    final error = ApiChecker.checkApi(response);
    if (error != null) throw Exception(error);
    final body = response.body;
    final list = body is Map ? body['data'] : body;
    if (list is! List) return [];
    return list.whereType<Map>().map(Map<String, dynamic>.from).toList();
  }

  Future<List<DiscussionTopic>> _fetchThreads() async {
    final list = await _getList(
      '${ApiEndPoints.discussionTopics}'
      '?courseId=${subject.courseId}&subjectId=${subject.subjectId}',
    );
    return list
        .map(DiscussionTopic.fromJson)
        .where((t) => t.academicSession == subject.academicSessionId)
        .toList();
  }

  Future<void> _onLoad(
    LoadForum event,
    Emitter<DiscussionTopicState> emit,
  ) async {
    emit(state.copyWith(loading: true));
    try {
      final units = (await _getList(
        '${ApiEndPoints.getUnitsBySubject}?subjectId=${subject.subjectId}',
      )).map(SyllabusUnit.fromJson).toList();
      final threads = await _fetchThreads();
      emit(state.copyWith(loading: false, units: units, threads: threads));
      if (units.isNotEmpty) add(SelectUnit(state.unitId ?? units.first.id));
    } catch (e) {
      emit(state.copyWith(loading: false, error: '$e'));
    }
  }

  Future<void> _onSelectUnit(
    SelectUnit event,
    Emitter<DiscussionTopicState> emit,
  ) async {
    emit(state.copyWith(
      unitId: event.unitId,
      topicsLoading: true,
      topics: [],
    ));
    try {
      final topics = (await _getList(
        '${ApiEndPoints.getTopicsByUnit}?unitId=${event.unitId}',
      )).map(SyllabusTopic.fromJson).toList();
      // Ignore a slow reply for a unit the user has already left.
      if (state.unitId != event.unitId) return;
      emit(state.copyWith(topicsLoading: false, topics: topics));
    } catch (e) {
      if (state.unitId != event.unitId) return;
      emit(state.copyWith(topicsLoading: false, error: '$e'));
    }
  }

  Future<void> _onCreate(
    CreateThread event,
    Emitter<DiscussionTopicState> emit,
  ) async {
    if (state.saving) return;
    emit(state.copyWith(saving: true));
    try {
      final response = await _api.postAuthData(
        ApiEndPoints.discussionTopics,
        body: {
          'subjectTeacherAllotmentId': subject.allotmentId,
          'syllabusTopicId': event.topicId,
          'title': event.title,
          'message': event.message,
          'mentions': <int>[],
        },
      );
      final error = ApiChecker.checkApi(response);
      if (error != null) throw Exception(error);
    } catch (e) {
      emit(state.copyWith(saving: false, saveError: '$e'));
      return;
    }
    var threads = state.threads;
    try {
      threads = await _fetchThreads();
    } catch (_) {
      // Posted already; pull to refresh will show it.
    }
    emit(state.copyWith(
      saving: false,
      threads: threads,
      createdCount: state.createdCount + 1,
    ));
  }
}
