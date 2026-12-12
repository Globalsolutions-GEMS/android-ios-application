import 'dart:io';

import 'package:flutter/foundation.dart';

import '../model/student_assignment_model.dart';

@immutable
abstract class StudentAssignmentSubmitEvent {
  const StudentAssignmentSubmitEvent();
}

class SubmitStudentAssignment extends StudentAssignmentSubmitEvent {
  const SubmitStudentAssignment({
    required this.assignment,
    required this.answer,
    this.file,
  });

  final StudentAssignment assignment;
  final String answer;
  final File? file;
}