import 'package:flutter/foundation.dart';

import '../model/workarea_subject_model.dart';

@immutable
abstract class WorkAreaSubjectState {
  const WorkAreaSubjectState();
}

class WorkAreaSubjectInitial extends WorkAreaSubjectState {
  const WorkAreaSubjectInitial();
}

class WorkAreaSubjectLoading extends WorkAreaSubjectState {
  const WorkAreaSubjectLoading();
}

class WorkAreaSubjectsLoaded extends WorkAreaSubjectState {
  const WorkAreaSubjectsLoaded(
    this.subjects, {
    this.activeSessionName,
    this.noActiveSession = false,
  });

  final List<WorkAreaSubject> subjects;

  /// Name of the active attendance session (null when none is active).
  final String? activeSessionName;

  /// True when no attendance session config is active (same as web).
  final bool noActiveSession;
}

class WorkAreaSubjectFailure extends WorkAreaSubjectState {
  const WorkAreaSubjectFailure(this.message);

  final String message;
}