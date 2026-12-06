import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../firebase/db_managers/event_db_manager.dart';
import '../../models/event/event_head.dart';
import '../../src/localization/app_localizations.dart';
import '../../utility/app_context.dart';
import '../../utility/dialog_manager.dart';
import '../../utility/event_context.dart';
import '../../utility/parent_link.dart';
import '../../utility/post_title_attendees.dart';
import '../../utility/responsive_layout.dart';
import '../../widgets/catalog/cell_group_picker.dart';
import '../../widgets/catalog/post_tag_picker.dart';
import '../../widgets/posts/lead_speaker_field.dart';
import 'select_period_parent_page.dart';

class EditHeadDetailsPage extends StatefulWidget {
  const EditHeadDetailsPage({super.key, required this.eventContext});
  final EventContext eventContext;

  @override
  State<EditHeadDetailsPage> createState() => _EditHeadDetailsPageState();
}

class _EditHeadDetailsPageState extends State<EditHeadDetailsPage> {
  late final TextEditingController _tecTitle, _tecSubtitle;
  late final String _originalTitle, _originalSubtitle;
  late final List<String> _originalLeadSpeakerUIDs;
  late final List<String> _originalTagIDs;
  late final List<String> _originalCellGroupIDs;
  late final bool _originalIsPeriodParent;
  late final String? _originalParentID;

  @override
  void initState() {
    _originalTitle = widget.eventContext.head.title;
    _originalSubtitle = widget.eventContext.head.subtitle;
    _originalLeadSpeakerUIDs = _currentLeadSpeakerUIDs;
    _originalTagIDs = List<String>.from(widget.eventContext.head.tagIDs);
    _originalCellGroupIDs =
        List<String>.from(widget.eventContext.head.cellGroupIDs);
    _originalIsPeriodParent = widget.eventContext.metadata.isPeriodParent;
    _originalParentID = widget.eventContext.metadata.parentID;
    _tecSubtitle = TextEditingController(text: _originalSubtitle);
    _tecTitle = TextEditingController(text: _originalTitle);
    super.initState();
    if (!widget.eventContext.hasLoadedAttendance &&
        widget.eventContext.id.isNotEmpty) {
      unawaited(_loadAttendanceForTitle());
    }
  }

  Future<void> _loadAttendanceForTitle() async {
    try {
      final attendance =
          await EventSupplementalDBManager(widget.eventContext.id)
              .fetchAttendance();
      if (!mounted) return;
      widget.eventContext.setFetchedAttendance(
        attendance,
        forceReplace: !widget.eventContext.isAttendanceDirty,
      );
      setState(() {});
    } catch (error) {
      debugPrint('Could not load attendance for the title: $error');
    }
  }

  @override
  void dispose() {
    _tecTitle.dispose();
    _tecSubtitle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Apply title/subtitle before pop — canPop: true lost edits after the
    // WillPopScope → PopScope migration.
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        _applyEditsAndPop();
      },
      child: Scaffold(
        appBar: AppBar(title: const Text('Title & details')),
        body: _buildBody(),
      ),
    );
  }

  void _applyEditsAndPop() {
    final newTitle = _tecTitle.text.trim();
    final newSubtitle = _tecSubtitle.text.trim();
    if (newTitle.isEmpty || newSubtitle.isEmpty) {
      DialogManager.showAlertDialog(
        context: context,
        title: 'Empty Fields',
        content:
            'Please make sure that the title or subtitle fields are not left empty before leaving',
      );
      return;
    }

    final titleChanged = _originalTitle.compareTo(newTitle) != 0;
    final subtitleChanged = _originalSubtitle.compareTo(newSubtitle) != 0;
    final leadSpeakerChanged =
        !_sameOrderedIds(_currentLeadSpeakerUIDs, _originalLeadSpeakerUIDs);
    final tagsChanged =
        !_sameIdLists(_originalTagIDs, widget.eventContext.head.tagIDs);
    final cellGroupsChanged = !_sameIdLists(
        _originalCellGroupIDs, widget.eventContext.head.cellGroupIDs);
    final periodChanged =
        widget.eventContext.metadata.isPeriodParent != _originalIsPeriodParent;
    final parentChanged =
        widget.eventContext.metadata.parentID != _originalParentID;

    if (titleChanged || subtitleChanged) {
      widget.eventContext.head.setTitle(newTitle);
      widget.eventContext.head.setSubtitle(newSubtitle);
    }
    if (titleChanged ||
        subtitleChanged ||
        leadSpeakerChanged ||
        tagsChanged ||
        cellGroupsChanged ||
        periodChanged ||
        parentChanged) {
      widget.eventContext.allowSavingOfTheEdit();
    }
    Navigator.of(context).pop();
  }

  bool _sameIdLists(List<String> a, List<String> b) {
    if (a.length != b.length) return false;
    final setA = a.toSet();
    return b.every(setA.contains);
  }

  bool _sameOrderedIds(List<String> a, List<String> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  List<String> get _currentLeadSpeakerUIDs {
    final fromMeta = widget.eventContext.metadata.leadSpeakerUIDs;
    if (fromMeta.isNotEmpty) return List<String>.from(fromMeta);
    return widget.eventContext.head.leadSpeakers
        .map((speaker) => speaker.uid)
        .toList();
  }

  bool get _canEditParentStructure {
    final appContext = Provider.of<AppContext>(context, listen: false);
    return widget.eventContext.isUserAuthor(appContext.currentUser.id) ||
        appContext.currentUser.isAreaAdmin;
  }

  bool get _hasAttendees {
    final attendance = widget.eventContext.attendance;
    return attendance != null && attendance.attendees.isNotEmpty;
  }

  void _appendAttendeesToTitle() {
    final l10n = AppLocalizations.of(context)!;
    final attendance = widget.eventContext.attendance;
    if (attendance == null || attendance.attendees.isEmpty) return;
    final appContext = Provider.of<AppContext>(context, listen: false);
    final names = PostTitleAttendees.shortenedNames(
      attendance.attendees,
      appContext.userById,
    );
    if (names.isEmpty) {
      _showTitleSnack(l10n.postTitleAddAttendeesNoNames);
      return;
    }
    if (_tecTitle.text.trim().isEmpty) {
      _showTitleSnack(l10n.postTitleAddAttendeesNeedTitle);
      return;
    }
    final next = PostTitleAttendees.appendToTitle(
      title: _tecTitle.text,
      shortenedNames: names,
    );
    if (next == null) {
      _showTitleSnack(l10n.postTitleAddAttendeesTooLong);
      return;
    }
    _tecTitle.text = next;
  }

  void _showTitleSnack(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Widget _buildBody() {
    final l10n = AppLocalizations.of(context)!;
    final appContext = Provider.of<AppContext>(context);
    final double gutter = ResponsiveLayout.horizontalGutter(
        MediaQuery.sizeOf(context).width,
        narrowPadding: 12);
    final bool relatedOpen = widget.eventContext.metadata.isPeriodParent ||
        (widget.eventContext.metadata.parentID?.isNotEmpty ?? false);

    return ListView(
      padding: EdgeInsets.fromLTRB(gutter, 12, gutter, 24),
      children: [
        _DetailsSectionCard(
          icon: Icons.title,
          title: 'Basics',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: _tecTitle,
                maxLength: PostTitleAttendees.maxLength,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Title',
                  hintText: 'Make it snappy!',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.short_text),
                ),
              ),
              if (_hasAttendees)
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton(
                    onPressed: _appendAttendeesToTitle,
                    child: Text(l10n.postTitleAddAttendees),
                  ),
                ),
              const SizedBox(height: 12),
              TextField(
                controller: _tecSubtitle,
                maxLength: 128,
                maxLines: null,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Subtitle',
                  hintText: 'A short description of the post',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.notes),
                  alignLabelWithHint: true,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        PostTagPicker(
          allTags: appContext.allPostTags,
          selectedTagIDs: Set<String>.from(widget.eventContext.head.tagIDs),
          onChanged: (selected) => _onTagsChanged(appContext, selected),
        ),
        const SizedBox(height: 12),
        CellGroupPicker(
          allGroups: appContext.allCellGroups,
          selectedCellGroupIDs:
              Set<String>.from(widget.eventContext.head.cellGroupIDs),
          onChanged: (selected) {
            setState(() {
              widget.eventContext.applyCellGroupIDs(selected.toList());
            });
          },
        ),
        const SizedBox(height: 12),
        _buildLeadSpeakerCard(),
        if (_canEditParentStructure) ...[
          const SizedBox(height: 12),
          _buildRelatedPostsCard(
            appContext,
            initiallyExpanded: relatedOpen,
            moreLabel: l10n.titleDetailsMoreOptions,
          ),
        ],
      ],
    );
  }

  void _onTagsChanged(AppContext appContext, Set<String> selected) {
    setState(() {
      widget.eventContext.applyTagIDs(selected.toList());
    });
  }

  Widget _buildLeadSpeakerCard() {
    return _DetailsSectionCard(
      icon: Icons.record_voice_over_outlined,
      title: 'Speakers',
      child: LeadSpeakerField(
        eventContext: widget.eventContext,
        onChanged: () => setState(() {}),
      ),
    );
  }

  Widget _buildRelatedPostsCard(
    AppContext appContext, {
    required bool initiallyExpanded,
    required String moreLabel,
  }) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final parentID = widget.eventContext.metadata.parentID;
    final EventHead? parentHead = _resolveParentHead(appContext, parentID);
    final bool isPeriodParent = widget.eventContext.metadata.isPeriodParent;

    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colorScheme.outline.withValues(alpha: 0.12)),
      ),
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        initiallyExpanded: initiallyExpanded,
        leading: Icon(Icons.account_tree_outlined,
            color: colorScheme.onSurfaceVariant),
        title: Text(
          moreLabel,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        subtitle: Text(
          'Related posts · period parent',
          style: theme.textTheme.bodySmall?.copyWith(
            color: colorScheme.onSurfaceVariant,
          ),
        ),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        children: [
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            secondary: Icon(
              isPeriodParent ? Icons.flag : Icons.flag_outlined,
              color: isPeriodParent
                  ? colorScheme.primary
                  : colorScheme.onSurfaceVariant,
            ),
            title: const Text('Period parent'),
            subtitle: const Text('Allow other posts to attach under this one'),
            value: isPeriodParent,
            onChanged: (value) {
              setState(() => widget.eventContext.applyIsPeriodParent(value));
            },
          ),
          const Divider(height: 24),
          Text(
            'Parent post',
            style: theme.textTheme.labelLarge?.copyWith(
              color: colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Material(
            color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.35),
            borderRadius: BorderRadius.circular(12),
            child: ListTile(
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
              leading: CircleAvatar(
                backgroundColor: colorScheme.primaryContainer,
                child: Icon(
                  Icons.account_tree,
                  size: 20,
                  color: colorScheme.onPrimaryContainer,
                ),
              ),
              title: Text(
                parentHead?.title ??
                    (parentID == null ? 'No parent' : 'Parent unavailable'),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              subtitle: Text(
                parentHead?.subtitle.trim().isNotEmpty == true
                    ? parentHead!.subtitle
                    : (parentID == null
                        ? 'Tap to attach under a period parent'
                        : 'id: $parentID'),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              trailing: parentID == null
                  ? Icon(Icons.chevron_right,
                      color: colorScheme.onSurfaceVariant)
                  : IconButton(
                      tooltip: 'Clear parent',
                      onPressed: () {
                        setState(() => widget.eventContext.applyParentID(null));
                      },
                      icon: const Icon(Icons.close),
                    ),
              onTap: _onPickParentTap,
            ),
          ),
        ],
      ),
    );
  }

  EventHead? _resolveParentHead(AppContext appContext, String? parentID) {
    if (parentID == null || parentID.isEmpty) return null;
    return appContext.headById(parentID);
  }

  Future<void> _onPickParentTap() async {
    final result = await Navigator.push<String>(
      context,
      MaterialPageRoute(
        builder: (_) => SelectPeriodParentPage(
          currentParentID: widget.eventContext.metadata.parentID,
          excludePostID: widget.eventContext.id,
        ),
      ),
    );
    if (result == null || !mounted) return;

    final String? newParentID = result.isEmpty ? null : result;
    if (newParentID == widget.eventContext.metadata.parentID) return;

    final appContext = Provider.of<AppContext>(context, listen: false);
    final createsCycle = ParentLink.wouldCreateCycle(
      postId: widget.eventContext.id,
      newParentId: newParentID,
      childrenOf: (id) {
        if (id == widget.eventContext.id) {
          return List<String>.from(
              widget.eventContext.metadata.childrenPostIDs);
        }
        final cached = appContext.getMetadata(id);
        return cached == null
            ? const <String>[]
            : List<String>.from(cached.childrenPostIDs);
      },
    );
    if (createsCycle) {
      if (!mounted) return;
      await DialogManager.showAlertDialog(
        context: context,
        title: 'Invalid parent',
        content:
            'That post is this post or one of its related children. Choose a different period parent.',
      );
      return;
    }

    setState(() => widget.eventContext.applyParentID(newParentID));
  }
}

/// Section card matching add-post / edit-schedule styling (header strip + body).
class _DetailsSectionCard extends StatelessWidget {
  const _DetailsSectionCard({
    required this.icon,
    required this.title,
    required this.child,
  });

  final IconData icon;
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colorScheme.outline.withValues(alpha: 0.12)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
            child: Row(
              children: [
                Icon(icon, size: 18, color: colorScheme.onSurfaceVariant),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: child,
          ),
        ],
      ),
    );
  }
}
