import 'package:flutter/foundation.dart';

import '../model/broadcast_model.dart';

@immutable
abstract class BroadcastListState {
  const BroadcastListState();
}

class BroadcastListInitial extends BroadcastListState {
  const BroadcastListInitial();
}

class BroadcastListLoading extends BroadcastListState {
  const BroadcastListLoading();
}

/// [error] / [info] are one-time messages for a snackbar (delete result).
class BroadcastListLoaded extends BroadcastListState {
  const BroadcastListLoaded(this.items, {this.error, this.info});

  final List<BroadcastItem> items;
  final String? error;
  final String? info;
}

class BroadcastListFailed extends BroadcastListState {
  const BroadcastListFailed(this.message);

  final String message;
}