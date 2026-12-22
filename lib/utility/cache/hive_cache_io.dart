import 'package:flutter/foundation.dart';

/// Cache reads and writes must not fail a load that already has network data.
class HiveCacheIo {
  HiveCacheIo._();

  static Future<T> readOr<T>(
    Future<T> Function() read,
    T fallback, {
    required String label,
  }) async {
    try {
      return await read();
    } catch (e) {
      debugPrint('$label: $e');
      return fallback;
    }
  }

  /// Returns true when [write] completed.
  static Future<bool> writeBestEffort(
    Future<void> Function() write, {
    required String label,
  }) async {
    try {
      await write();
      return true;
    } catch (e) {
      debugPrint('$label: $e');
      return false;
    }
  }
}
