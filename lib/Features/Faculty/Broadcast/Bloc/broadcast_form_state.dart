import 'package:flutter/foundation.dart';

import '../model/broadcast_model.dart';

@immutable
abstract class BroadcastFormState {
  const BroadcastFormState();
}

class BroadcastFormLoading extends BroadcastFormState {
  const BroadcastFormLoading();
}

class BroadcastFormLoadFailed extends BroadcastFormState {
  const BroadcastFormLoadFailed(this.message);

  final String message;
}

/// Courses loaded. [error] is a one-time snackbar message after a failed submit.
class BroadcastFormReady extends BroadcastFormState {
  const BroadcastFormReady(
    this.courses, {
    this.submitting = false,
    this.error,
  });

  final List<BroadcastCourse> courses;
  final bool submitting;
  final String? error;
}

/// Emitted once after a successful create (screen should close).
class BroadcastFormSaved extends BroadcastFormState {
  const BroadcastFormSaved();
}