/// Detects and recovers from Hive's web IndexedDB lifecycle failures.
///
/// Safari (and some in-app browsers) close IndexedDB while a tab is in the
/// background. Hive keeps the old `IDBDatabase` handle, so the next
/// `transaction` throws `InvalidStateError: ... database connection is closing`.
/// A concurrent `Hive.close()` during reopen surfaces as `Box has already been
/// closed` or `Box not found`.
class HiveIndexedDbErrors {
  HiveIndexedDbErrors._();

  /// True when [error] is a closed / closing IndexedDB connection.
  static bool isClosingConnection(Object? error) {
    if (error == null) return false;
    final text = error.toString().toLowerCase();
    if (text.contains('database connection is closing')) return true;
    if (text.contains('connection to indexed database server lost')) {
      return true;
    }
    if (text.contains('invalidstateerror') && text.contains('transaction')) {
      return true;
    }
    if (text.contains('idbdatabase') && text.contains('closing')) return true;
    return false;
  }

  /// True when Hive work should wait for boxes to reopen and try again.
  static bool shouldReopen(Object? error) {
    if (isClosingConnection(error)) return true;
    if (error == null) return false;
    final text = error.toString().toLowerCase();
    if (text.contains('box has already been closed')) return true;
    if (text.contains('box not found')) return true;
    return false;
  }

  /// Runs [action]. On a recoverable Hive / IndexedDB failure, awaits [reopen]
  /// and tries [action] once more.
  static Future<T> runWithRecovery<T>({
    required Future<T> Function() action,
    required Future<void> Function() reopen,
    bool recover = true,
  }) async {
    try {
      return await action();
    } catch (error, stackTrace) {
      if (!recover || !shouldReopen(error)) {
        Error.throwWithStackTrace(error, stackTrace);
      }
      await reopen();
      return await action();
    }
  }
}
