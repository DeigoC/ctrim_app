import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import 'app_links.dart';

/// A load failure plus the stack from the catch site, when one was kept.
class LoadFailure {
  const LoadFailure(this.error, [this.stackTrace]);

  final Object error;
  final StackTrace? stackTrace;

  /// Wraps [error] so a later copy can include [stackTrace].
  ///
  /// Reuses an existing [LoadFailure] unless a new stack is supplied.
  static Object capture(Object error, [StackTrace? stackTrace]) {
    if (error is LoadFailure) {
      if (stackTrace == null || error.stackTrace != null) return error;
      return LoadFailure(error.error, stackTrace);
    }
    final resolved = stackTrace ?? (error is Error ? error.stackTrace : null);
    return LoadFailure(error, resolved);
  }

  static Object unwrap(Object error) =>
      error is LoadFailure ? error.error : error;

  static StackTrace? stackOf(Object error, [StackTrace? fallback]) {
    if (error is LoadFailure && error.stackTrace != null) {
      return error.stackTrace;
    }
    if (fallback != null) return fallback;
    final inner = unwrap(error);
    return inner is Error ? inner.stackTrace : null;
  }

  @override
  String toString() => unwrap(error).toString();
}

/// Detects environment / storage failures that often break inside in-app
/// browsers (Messenger, Instagram, etc.) and builds a shareable page URL.
class LoadErrorGuidance {
  LoadErrorGuidance._();

  /// True when [error] looks like IndexedDB / Hive web-storage lifecycle
  /// failure — typically "open this page in Chrome or Safari" territory.
  static bool suggestsOpenInDedicatedBrowser(Object? error) {
    if (error == null) return false;
    final text = LoadFailure.unwrap(error).toString().toLowerCase();
    if (text.contains('idbdatabase') || text.contains('indexeddb')) {
      return true;
    }
    if (text.contains('database connection is closing')) {
      return true;
    }
    if (text.contains('invalidstateerror') && text.contains('transaction')) {
      return true;
    }
    return false;
  }

  /// Public URL for the page the user is on, for opening outside an in-app
  /// browser. Prefers the go_router path on [AppLinks.webOrigin]; falls back
  /// to the current web location, then the site home.
  static String pageUrl(BuildContext context) {
    final fromRouter = _routerPageUrl(context);
    if (fromRouter != null) return fromRouter;
    if (kIsWeb) {
      final base = Uri.base;
      if (base.hasScheme && base.host.isNotEmpty) {
        return base.toString();
      }
    }
    return AppLinks.webOrigin;
  }

  /// Text block users can copy when reporting a failure.
  static String shareableDetails({
    required Object error,
    required String pageUrl,
    StackTrace? stackTrace,
  }) {
    final inner = LoadFailure.unwrap(error);
    final stack = LoadFailure.stackOf(error, stackTrace);
    final buffer = StringBuffer()
      ..writeln('Page: $pageUrl')
      ..write('Error: $inner');
    final stackText = stack?.toString().trim() ?? '';
    if (stackText.isNotEmpty) {
      buffer
        ..writeln()
        ..writeln('Stack:')
        ..write(stackText);
    }
    return buffer.toString();
  }

  static String? _routerPageUrl(BuildContext context) {
    try {
      final uri = GoRouterState.of(context).uri;
      final path = uri.path.isEmpty ? '/' : uri.path;
      final query = uri.hasQuery ? '?${uri.query}' : '';
      return '${AppLinks.webOrigin}$path$query';
    } catch (_) {
      return null;
    }
  }
}
