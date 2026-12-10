import 'package:flutter/foundation.dart';

import '../model/student_subject_model.dart';

@immutable
abstract class StudentSubjectsState {
  const StudentSubjectsState();
}

class StudentSubjectsInitial extends StudentSubjectsState {
  const StudentSubjectsInitial();
}

class StudentSubjectsLoading extends StudentSubjectsState {
  const StudentSubjectsLoading();
}

class StudentSubjectsLoaded extends StudentSubjectsState {
  const StudentSubjectsLoaded(this.subjects);

  final List<StudentSubject> subjects;
}

class StudentSubjectsFailed extends StudentSubjectsState {
  const StudentSubjectsFailed(this.message);

  final String message;
}