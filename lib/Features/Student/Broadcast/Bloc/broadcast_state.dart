import 'package:flutter/foundation.dart';

import '../model/broadcast_model.dart';

@immutable
abstract class StudentBroadcastState {
  const StudentBroadcastState();
}

class StudentBroadcastInitial extends StudentBroadcastState {
  const StudentBroadcastInitial();
}

class StudentBroadcastLoading extends StudentBroadcastState {
  const StudentBroadcastLoading();
}

class StudentBroadcastLoaded extends StudentBroadcastState {
  const StudentBroadcastLoaded(this.items);

  final List<StudentBroadcastItem> items;
}

class StudentBroadcastFailed extends StudentBroadcastState {
  const StudentBroadcastFailed(this.message);

  final String message;
}