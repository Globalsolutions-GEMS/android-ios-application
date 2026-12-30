import 'dart:io';

import 'package:flutter/foundation.dart';

import '../model/broadcast_model.dart';

@immutable
abstract class BroadcastFormEvent {
  const BroadcastFormEvent();
}

class LoadBroadcastCourses extends BroadcastFormEvent {
  const LoadBroadcastCourses();
}

class SubmitBroadcast extends BroadcastFormEvent {
  const SubmitBroadcast({
    required this.course,
    required this.title,
    required this.message,
    required this.validTill,
    this.attachment,
  });

  final BroadcastCourse course;
  final String title;
  final String message;
  final DateTime validTill;
  final File? attachment;
}