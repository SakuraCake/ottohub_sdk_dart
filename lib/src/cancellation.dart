import 'dart:async';

/// Cancels an in-flight SDK request when the transport supports aborting it.
class OttohubCancellationToken {
  final Completer<void> _cancelled = Completer<void>();

  /// Whether [cancel] has already been called.
  bool get isCancelled => _cancelled.isCompleted;

  /// Completes when the request should stop.
  Future<void> get whenCancelled => _cancelled.future;

  /// Cancels a request using this token. Repeated calls have no effect.
  void cancel() {
    if (!_cancelled.isCompleted) _cancelled.complete();
  }
}
