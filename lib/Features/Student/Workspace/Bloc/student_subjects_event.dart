import 'package:flutter/foundation.dart';

@immutable
abstract class StudentSubjectsEvent {
  const StudentSubjectsEvent();
}

/// Loads subjects of the logged-in student.
class LoadStudentSubjects extends StudentSubjectsEvent {
  const LoadStudentSubjects();
}