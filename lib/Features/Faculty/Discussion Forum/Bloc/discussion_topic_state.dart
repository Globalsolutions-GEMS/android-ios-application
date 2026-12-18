import 'package:erp_app/Features/Faculty/Syllabus Upload/model/create_syllabus_model.dart';

import '../model/discussion_model.dart';

class DiscussionTopicState {
  const DiscussionTopicState({
    this.loading = true,
    this.error,
    this.units = const [],
    this.unitId,
    this.topicsLoading = false,
    this.topics = const [],
    this.threads = const [],
    this.saving = false,
    this.saveError,
    this.createdCount = 0,
  });

  final bool loading;
  final String? error;
  final List<SyllabusUnit> units;
  final int? unitId;
  final bool topicsLoading;
  final List<SyllabusTopic> topics;
  final List<DiscussionTopic> threads;
  final bool saving;
  final String? saveError;
  final int createdCount;

  /// [error] and [saveError] are cleared unless passed again.
  DiscussionTopicState copyWith({
    bool? loading,
    String? error,
    List<SyllabusUnit>? units,
    int? unitId,
    bool? topicsLoading,
    List<SyllabusTopic>? topics,
    List<DiscussionTopic>? threads,
    bool? saving,
    String? saveError,
    int? createdCount,
  }) {
    return DiscussionTopicState(
      loading: loading ?? this.loading,
      error: error,
      units: units ?? this.units,
      unitId: unitId ?? this.unitId,
      topicsLoading: topicsLoading ?? this.topicsLoading,
      topics: topics ?? this.topics,
      threads: threads ?? this.threads,
      saving: saving ?? this.saving,
      saveError: saveError,
      createdCount: createdCount ?? this.createdCount,
    );
  }
}
