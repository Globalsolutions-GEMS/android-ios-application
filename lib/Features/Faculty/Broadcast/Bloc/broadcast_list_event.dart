import 'package:flutter/foundation.dart';

@immutable
abstract class BroadcastListEvent {
  const BroadcastListEvent();
}

class LoadBroadcasts extends BroadcastListEvent {
  const LoadBroadcasts();
}

class DeleteBroadcast extends BroadcastListEvent {
  const DeleteBroadcast(this.id);

  final int id;
}