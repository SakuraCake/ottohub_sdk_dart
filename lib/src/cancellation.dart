import 'dart:async';

/// Signals cancellation to SDK HTTP requests that use this token.
///
/// The SDK stops waiting for a cancelled request. Aborting network I/O
/// depends on the transport. A cancelled token stays cancelled.
class OttohubCancellationToken {
  final Completer<void> _cancelled = Completer<void>();

  /// Whether [cancel] has already been called.
  bool get isCancelled => _cancelled.isCompleted;

  /// Completes when [cancel] is called.
  Future<void> get whenCancelled => _cancelled.future;

  /// Signals all requests using this token to stop. Repeated calls have no
  /// effect.
  void cancel() {
    if (!_cancelled.isCompleted) _cancelled.complete();
  }
}
