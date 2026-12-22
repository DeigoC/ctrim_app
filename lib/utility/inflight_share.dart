/// Shares one in-flight [Future] so overlapping callers wait on the same work.
///
/// A [forceRefresh] caller waits for a cache-aware fetch to settle, then starts
/// its own run. Two force refreshes, or a cache-aware call while any fetch is
/// running, share the in-flight future.
class InflightShare<T> {
  Future<T>? _inflight;
  bool _inflightForceRefresh = false;

  Future<T> share({
    required bool forceRefresh,
    required Future<T> Function() start,
  }) {
    final existing = _inflight;
    if (existing != null) {
      if (!forceRefresh || _inflightForceRefresh) {
        return existing;
      }
      return _shareAfter(existing, start);
    }

    _inflightForceRefresh = forceRefresh;
    late final Future<T> run;
    run = start().whenComplete(() {
      if (identical(_inflight, run)) {
        _inflight = null;
        _inflightForceRefresh = false;
      }
    });
    _inflight = run;
    return run;
  }

  Future<T> _shareAfter(
    Future<T> existing,
    Future<T> Function() start,
  ) async {
    try {
      await existing;
    } catch (_) {
      // The waiting force refresh still runs after a failed cache-aware fetch.
    }
    return share(forceRefresh: true, start: start);
  }

  void reset() {
    _inflight = null;
    _inflightForceRefresh = false;
  }
}
