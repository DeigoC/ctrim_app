import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../firebase/db_managers/cell_group_db_manager.dart';
import '../../firebase/db_managers/event_db_manager.dart';
import '../../firebase/db_managers/post_template_db_manager.dart';
import '../../models/cell_group.dart';
import '../../models/post_template.dart';
import '../../src/localization/app_localizations.dart';
import '../../utility/app_context.dart';
import '../../utility/blank_post_template.dart';
import '../../utility/cell_group_meeting_setup.dart';
import '../../utility/create_post_permalink_resolve.dart';
import '../../utility/event_context.dart';
import '../../utility/load_error_guidance.dart';
import '../../widgets/common/load_progress_body.dart';
import '../../widgets/common/permalink_app_bar_leading.dart';
import '../../widgets/common/permalink_role_gate.dart';
import 'add_event_page.dart';
import 'post_templates/start_post_from_template.dart';

/// Resolves a create-post permalink, runs the date / preset wizard, then
/// shows [AddEventPage].
class CreatePostPermalinkPage extends StatelessWidget {
  const CreatePostPermalinkPage.forTemplate({
    super.key,
    required this.templateId,
    this.cellGroupId,
    this.parentId,
  }) : groupId = null;

  const CreatePostPermalinkPage.forMeeting({
    super.key,
    required this.groupId,
  })  : templateId = null,
        cellGroupId = null,
        parentId = null;

  final String? templateId;
  final String? cellGroupId;
  final String? parentId;
  final String? groupId;

  bool get _isMeeting => groupId != null;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return PermalinkRoleGate(
      pageTitle:
          _isMeeting ? l10n.createMeetingPageTitle : l10n.createPostPageTitle,
      allow: (user) => user.canManagePostTemplates,
      deniedMessage: l10n.permalinkCreatePostDenied,
      builder: (_) => _CreatePostPermalinkBody(
        templateId: templateId,
        cellGroupId: cellGroupId,
        parentId: parentId,
        groupId: groupId,
      ),
    );
  }
}

class _CreatePostPermalinkBody extends StatefulWidget {
  const _CreatePostPermalinkBody({
    required this.templateId,
    required this.cellGroupId,
    required this.parentId,
    required this.groupId,
  });

  final String? templateId;
  final String? cellGroupId;
  final String? parentId;
  final String? groupId;

  @override
  State<_CreatePostPermalinkBody> createState() =>
      _CreatePostPermalinkBodyState();
}

class _CreatePostPermalinkBodyState extends State<_CreatePostPermalinkBody> {
  bool _loading = true;
  Object? _error;
  String? _errorTitle;
  bool _wizardStarted = false;
  bool _wizardCancelled = false;
  EventContext? _eventContext;

  bool get _isMeeting => widget.groupId != null;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _resolveAndStart();
    });
  }

  Future<void> _resolveAndStart() async {
    setState(() {
      _loading = true;
      _error = null;
      _errorTitle = null;
      _wizardCancelled = false;
      _eventContext = null;
    });

    final l10n = AppLocalizations.of(context)!;
    try {
      final resolved = _isMeeting
          ? await _resolveMeeting(l10n)
          : await _resolveTemplate(l10n);
      if (!mounted) return;
      if (resolved == null) return;

      setState(() => _loading = false);
      await _startWizard(resolved);
    } catch (e, st) {
      debugPrint('Create post permalink failed: $e\n$st');
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = LoadFailure.capture(e, st);
        _errorTitle = l10n.createPostLoadErrorTitle;
      });
    }
  }

  Future<_ResolvedCreatePost?> _resolveTemplate(AppLocalizations l10n) async {
    final appContext = context.read<AppContext>();
    final resolved = await CreatePostPermalinkResolve.resolveTemplate(
      templateId: widget.templateId,
      cellGroupId: widget.cellGroupId,
      parentId: widget.parentId,
      fetchTemplate: _fetchTemplate,
      catalogGroup: appContext.cellGroupById,
      fetchGroup: (id) => CellGroupDBManager().fetchGroup(id),
      sessionHead: appContext.headById,
      fetchHead: (id) => EventHeadDBManager().fetchHeadIfExists(id),
    );
    if (!mounted) return null;
    if (!resolved.ok) {
      setState(() {
        _loading = false;
        _error = _templateIssueMessage(l10n, resolved.issue!);
        _errorTitle = l10n.createPostLoadErrorTitle;
      });
      return null;
    }

    return _ResolvedCreatePost(
      template: resolved.template!,
      parentId: resolved.parentId,
      extraCellGroupIDs: resolved.extraCellGroupIDs,
    );
  }

  String _templateIssueMessage(
    AppLocalizations l10n,
    CreatePostTemplateIssue issue,
  ) {
    switch (issue) {
      case CreatePostTemplateIssue.missingTemplateId:
        return l10n.createPostMissingTemplate;
      case CreatePostTemplateIssue.templateMissing:
        return l10n.createPostTemplateMissing;
      case CreatePostTemplateIssue.cellGroupMissing:
        return l10n.createPostCellGroupMissing;
      case CreatePostTemplateIssue.parentMissing:
        return l10n.createPostParentMissing;
    }
  }

  Future<_ResolvedCreatePost?> _resolveMeeting(AppLocalizations l10n) async {
    final groupId = widget.groupId?.trim() ?? '';
    if (groupId.isEmpty) {
      setState(() {
        _loading = false;
        _error = l10n.createMeetingGroupMissing;
        _errorTitle = l10n.createPostLoadErrorTitle;
      });
      return null;
    }

    final appContext = context.read<AppContext>();
    CellGroup? group = appContext.cellGroupById(groupId);
    group ??= await CellGroupDBManager().fetchGroup(groupId);
    if (!mounted) return null;
    if (group == null) {
      setState(() {
        _loading = false;
        _error = l10n.createMeetingGroupMissing;
        _errorTitle = l10n.createPostLoadErrorTitle;
      });
      return null;
    }

    final parentId = group.meetingParentPostId;
    final templateId = group.meetingTemplateId;
    if (parentId == null ||
        parentId.isEmpty ||
        templateId == null ||
        templateId.isEmpty) {
      setState(() {
        _loading = false;
        _error = l10n.createMeetingSetupMissing;
        _errorTitle = l10n.createPostLoadErrorTitle;
      });
      return null;
    }

    final head = await EventHeadDBManager().fetchHeadIfExists(parentId);
    if (!mounted) return null;
    final issue = CellGroupMeetingSetup.parentIssue(
      exists: head != null,
      isPeriodParent: head?.isPeriodParent ?? false,
    );
    if (issue != null) {
      setState(() {
        _loading = false;
        _error = issue == CellGroupMeetingParentIssue.notPeriodParent
            ? l10n.cellGroupsMeetingParentNotPeriod
            : l10n.cellGroupsMeetingParentMissing;
        _errorTitle = l10n.cellGroupsMeetingParentInvalidTitle;
      });
      return null;
    }

    final template = await _fetchTemplate(templateId);
    if (!mounted) return null;
    if (template == null) {
      setState(() {
        _loading = false;
        _error = l10n.cellGroupsMeetingTemplateMissing;
        _errorTitle = l10n.cellGroupsMeetingTemplateInvalidTitle;
      });
      return null;
    }

    return _ResolvedCreatePost(
      template: template,
      parentId: parentId,
      extraCellGroupIDs: [group.id],
    );
  }

  Future<PostTemplate?> _fetchTemplate(String templateId) async {
    if (templateId == BlankPostTemplate.id) {
      return BlankPostTemplate.create();
    }
    return PostTemplateDBManager().fetchTemplate(templateId);
  }

  Future<void> _startWizard(_ResolvedCreatePost resolved) async {
    if (_wizardStarted) return;
    _wizardStarted = true;
    final eventContext = await preparePostFromTemplate(
      context: context,
      template: resolved.template,
      parentID: resolved.parentId,
      ensureCellGroupIDs: resolved.extraCellGroupIDs,
    );
    if (!mounted) return;
    if (eventContext == null) {
      setState(() => _wizardCancelled = true);
      PermalinkAppBarLeading.leave(context);
      return;
    }
    setState(() => _eventContext = eventContext);
  }

  @override
  Widget build(BuildContext context) {
    final draft = _eventContext;
    if (draft != null) {
      return AddEventPage(
        eventContext: draft,
        popParentRouteOnSave: false,
      );
    }

    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(
        leading: PermalinkAppBarLeading.homeOrNull(context),
        title: Text(
          _isMeeting ? l10n.createMeetingPageTitle : l10n.createPostPageTitle,
        ),
      ),
      body: LoadProgressBody(
        message: _wizardCancelled
            ? l10n.createPostLoading
            : (_loading
                ? (_isMeeting
                    ? l10n.cellGroupsAddMeetingChecking
                    : l10n.createPostLoading)
                : l10n.createPostLoading),
        completedSteps: _loading ? 0 : 1,
        totalSteps: 1,
        error: _error,
        errorTitle: _errorTitle ?? l10n.createPostLoadErrorTitle,
        onRetry: _error == null
            ? null
            : () {
                _wizardStarted = false;
                _resolveAndStart();
              },
        errorActionLabel: _error == null
            ? null
            : (PermalinkAppBarLeading.isRootPermalink(context)
                ? l10n.permalinkGoHome
                : MaterialLocalizations.of(context).backButtonTooltip),
        onErrorAction:
            _error == null ? null : () => PermalinkAppBarLeading.leave(context),
      ),
    );
  }
}

class _ResolvedCreatePost {
  const _ResolvedCreatePost({
    required this.template,
    required this.parentId,
    required this.extraCellGroupIDs,
  });

  final PostTemplate template;
  final String? parentId;
  final List<String> extraCellGroupIDs;
}
