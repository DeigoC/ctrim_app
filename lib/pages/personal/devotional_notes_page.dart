import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../firebase/db_managers/devotional_db_manager.dart';
import '../../firebase/functions_manager.dart';
import '../../models/cell_group.dart';
import '../../models/devotional_journal.dart';
import '../../models/user.dart';
import '../../src/localization/app_localizations.dart';
import '../../utility/app_context.dart';
import '../../utility/devotional_access.dart';
import '../../utility/dialog_manager.dart';
import '../../utility/load_error_guidance.dart';
import '../../widgets/common/load_progress_body.dart';
import '../../widgets/information/info_section_card.dart';
import '../../widgets/quill_editor_wrapper.dart';
import '../../widgets/responsive_content.dart';

@visibleForTesting
Future<DevotionalJournalEntry?> Function({
  required String userId,
  required String date,
})? debugDevotionalNotesFetchJournal;

@visibleForTesting
Future<void> Function({String? userId, String? cellGroupId})?
    debugDevotionalRefreshNoteReaders;

/// Prompt, then the whole Quill journal for one person and London date.
Future<void> openDevotionalNotes({
  required BuildContext context,
  required User target,
  required String date,
  required Iterable<CellGroup> targetGroups,
}) async {
  final l10n = AppLocalizations.of(context)!;
  final appContext = Provider.of<AppContext>(context, listen: false);
  if (!DevotionalAccess.canOpenNotes(
    viewer: appContext.currentUser,
    guest: appContext.isCurrentUserGuest,
    targetUserId: target.id,
    targetGroups: targetGroups,
  )) {
    return;
  }
  final confirmed = await DialogManager.showConfirmationDialog(
    context: context,
    title: l10n.devotionalsOpenNotesTitle,
    content: l10n.devotionalsOpenNotesBody,
    confirmText: l10n.devotionalsOpenNotesAction,
    cancelText: l10n.cancel,
  );
  if (!confirmed || !context.mounted) return;
  appContext.analytics.logDevotionalNotesOpen();
  await Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => DevotionalNotesPage(
        target: target,
        date: date,
        targetGroups: targetGroups.toList(),
      ),
    ),
  );
}

class DevotionalNotesPage extends StatefulWidget {
  const DevotionalNotesPage({
    super.key,
    required this.target,
    required this.date,
    required this.targetGroups,
  });

  final User target;
  final String date;
  final List<CellGroup> targetGroups;

  @override
  State<DevotionalNotesPage> createState() => _DevotionalNotesPageState();
}

class _DevotionalNotesPageState extends State<DevotionalNotesPage> {
  final DevotionalDBManager _db = DevotionalDBManager();
  final CloudFunctionManager _functions = CloudFunctionManager();
  bool _loading = true;
  Object? _error;
  DevotionalJournalEntry? _journal;
  bool _allowed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final appContext = Provider.of<AppContext>(context, listen: false);
    final allowed = DevotionalAccess.canOpenNotes(
      viewer: appContext.currentUser,
      guest: appContext.isCurrentUserGuest,
      targetUserId: widget.target.id,
      targetGroups: widget.targetGroups,
    );
    if (!allowed) {
      setState(() {
        _allowed = false;
        _loading = false;
      });
      return;
    }
    try {
      if (debugDevotionalRefreshNoteReaders != null) {
        await debugDevotionalRefreshNoteReaders!(userId: widget.target.id);
      } else if (!appContext.currentUser.isAreaAdmin) {
        await _functions.refreshDevotionalNoteReaders(userId: widget.target.id);
      }
      final journal = debugDevotionalNotesFetchJournal != null
          ? await debugDevotionalNotesFetchJournal!(
              userId: widget.target.id,
              date: widget.date,
            )
          : await _db.fetchJournal(
              userId: widget.target.id,
              date: widget.date,
            );
      if (!mounted) return;
      setState(() {
        _allowed = true;
        _journal = journal;
        _loading = false;
      });
    } catch (e, st) {
      debugPrint('Error loading devotional notes: $e\n$st');
      if (!mounted) return;
      setState(() {
        _allowed = true;
        _loading = false;
        _error = LoadFailure.capture(e, st);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final name = widget.target.fullname;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.devotionalsNotesTitle(name)),
      ),
      body: _loading
          ? LoadProgressBody(
              message: l10n.devotionalsNotesLoading,
              completedSteps: 0,
              totalSteps: 1,
            )
          : _error != null
              ? LoadProgressBody(
                  message: l10n.devotionalsNotesLoading,
                  completedSteps: 0,
                  totalSteps: 1,
                  error: _error,
                  onRetry: _load,
                )
              : ResponsiveContent(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                    children: [
                      if (!_allowed)
                        InfoSectionCard(
                          icon: Icons.lock_outline,
                          title: l10n.devotionalsNotesDenied,
                          content: Text(l10n.devotionalsNotesDeniedBody),
                        )
                      else if (_journal == null)
                        InfoSectionCard(
                          icon: Icons.menu_book_outlined,
                          title: l10n.devotionalsNotesMissing,
                          content: Text(l10n.devotionalsNotesMissingBody),
                        )
                      else
                        InfoSectionCard(
                          icon: Icons.menu_book_outlined,
                          title: widget.date,
                          subtitle: _journal!.submitted
                              ? l10n.devotionalsSubmitted
                              : l10n.devotionalsDraft,
                          content: QuillViewerWidget(
                            jsonContent: _journal!.body,
                          ),
                        ),
                    ],
                  ),
                ),
    );
  }
}
