import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../firebase/db_managers/event_db_manager.dart';
import '../../models/event/event_head.dart';
import '../../src/localization/app_localizations.dart';
import '../../utility/app_context.dart';
import '../../widgets/common/load_progress_body.dart';
import '../../widgets/common/permalink_app_bar_leading.dart';
import 'view_event_page.dart';
import '../../utility/load_error_guidance.dart';

/// Resolves a post id from the route (session, extra, or fetch) then shows
/// [ViewEventPage]. In-app opens should pass the session [EventHead] as extra
/// so discard-on-exit still mutates the shared instance. [forEdit] keeps the
/// page on `/post/:id/edit` after that load.
class OpenPostPage extends StatefulWidget {
  const OpenPostPage({
    super.key,
    required this.postId,
    this.initialHead,
    this.forEdit = false,
  });

  final String postId;
  final EventHead? initialHead;

  /// When true, [ViewEventPage] stays on the edit permalink after load.
  final bool forEdit;

  @override
  State<OpenPostPage> createState() => _OpenPostPageState();
}

class _OpenPostPageState extends State<OpenPostPage> {
  EventHeadDBManager? _headDb;

  EventHeadDBManager get _heads => _headDb ??= EventHeadDBManager();

  EventHead? _head;
  Object? _error;
  bool _missing = false;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    final extra = widget.initialHead;
    if (extra != null && extra.id == widget.postId) {
      _head = extra;
      _loading = false;
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _resolveHead();
    });
  }

  Future<void> _resolveHead() async {
    setState(() {
      _loading = true;
      _error = null;
      _missing = false;
    });

    if (widget.postId.isEmpty) {
      setState(() {
        _loading = false;
        _missing = true;
      });
      return;
    }

    final sessionHead = context.read<AppContext>().headById(widget.postId);
    if (sessionHead != null) {
      setState(() {
        _head = sessionHead;
        _loading = false;
      });
      return;
    }

    try {
      final fetched = await _heads.fetchHeadIfExists(widget.postId);
      if (!mounted) return;
      if (fetched == null) {
        setState(() {
          _loading = false;
          _missing = true;
        });
        return;
      }
      context.read<AppContext>().addOrUpdatePostHead(fetched);
      setState(() {
        _head = fetched;
        _loading = false;
      });
    } catch (e, st) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = LoadFailure.capture(e, st);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final head = _head;
    if (head != null) {
      final openedInApp =
          widget.initialHead != null && widget.initialHead!.id == widget.postId;
      return ViewEventPage(
        eventHead: head,
        analyticsSource: openedInApp ? 'in_app' : 'link',
        editPermalink: widget.forEdit,
      );
    }

    final l10n = AppLocalizations.of(context)!;
    final Object? progressError;
    final String errorTitle;
    if (_missing) {
      progressError = l10n.openPostNotFoundBody;
      errorTitle = l10n.openPostNotFoundTitle;
    } else if (_error != null) {
      progressError = _error;
      errorTitle = l10n.openPostLoadErrorTitle;
    } else {
      progressError = null;
      errorTitle = l10n.openPostLoadErrorTitle;
    }

    return Scaffold(
      appBar: AppBar(
        leading: PermalinkAppBarLeading.homeOrNull(context),
        title: Text(
          widget.forEdit ? l10n.editPostPageTitle : l10n.openPostPageTitle,
        ),
      ),
      body: LoadProgressBody(
        message: l10n.openPostLoading,
        completedSteps: _loading ? 0 : 1,
        totalSteps: 1,
        error: progressError,
        errorTitle: errorTitle,
        onRetry: progressError == null ? null : _resolveHead,
      ),
    );
  }
}
