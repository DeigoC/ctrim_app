import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../firebase/db_managers/season_programme_db_manager.dart';
import '../../../firebase/functions_manager.dart';
import '../../../models/event/event_head.dart';
import '../../../models/post_tag.dart';
import '../../../models/post_template.dart';
import '../../../models/season_programme.dart';
import '../../../src/localization/app_localizations.dart';
import '../../../utility/app_context.dart';
import '../../../utility/dialog_manager.dart';
import '../../../utility/season_programme_posts.dart';
import '../../../widgets/common/load_progress_body.dart';
import '../../../widgets/responsive_content.dart';
import 'season_programme_edit_page.dart';
import 'season_programme_fields.dart';
import 'season_programme_line_page.dart';
import '../../../utility/load_error_guidance.dart';

class SeasonProgrammeDetailPage extends StatefulWidget {
  const SeasonProgrammeDetailPage({
    super.key,
    required this.seasonId,
    required this.tags,
    required this.templates,
    required this.authorUserId,
  });

  final String seasonId;
  final List<PostTag> tags;
  final List<PostTemplate> templates;
  final String authorUserId;

  @override
  State<SeasonProgrammeDetailPage> createState() =>
      _SeasonProgrammeDetailPageState();
}

class _SeasonProgrammeDetailPageState extends State<SeasonProgrammeDetailPage> {
  final SeasonProgrammeDBManager _db = SeasonProgrammeDBManager();
  final DateFormat _dates = DateFormat.yMMMd();

  bool _loading = true;
  Object? _error;
  SeasonProgramme? _season;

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
    try {
      final fetched = await _db.fetch(widget.seasonId);
      final seasons = fetched == null
          ? const <SeasonProgramme>[]
          : await SeasonProgrammePosts.refreshTitleDenorms(
              [fetched],
              db: _db,
            );
      if (!mounted) return;
      setState(() {
        _season = seasons.isEmpty ? null : seasons.first;
        _loading = false;
      });
    } catch (e, stack) {
      debugPrint('Failed to load season: $e\n$stack');
      if (!mounted) return;
      setState(() {
        _error = LoadFailure.capture(e, stack);
        _loading = false;
      });
    }
  }

  Future<void> _persist(
    Future<void> Function(SeasonProgramme season) change, {
    String? fillPostTagId,
  }) async {
    final season = _season;
    final l10n = AppLocalizations.of(context)!;
    if (season == null) return;
    var savedConfig = false;
    final saved = await DialogManager.runWithProgressDialog(
      context: context,
      title: fillPostTagId == null
          ? l10n.seasonProgrammesSaving
          : l10n.seasonProgrammesFilling,
      errorDescription: (error) =>
          error is StateError ? error.message : l10n.seasonProgrammesSaveFailed,
      action: () async {
        await change(season);
        season.setMaintainerUserId(widget.authorUserId);
        await _db.updateConfig(season);
        savedConfig = true;
        final tagId = fillPostTagId?.trim() ?? '';
        if (tagId.isEmpty) return;
        try {
          await CloudFunctionManager().fillSeasonProgrammeNow(
            seasonId: season.id,
            postTagId: tagId,
          );
        } catch (e, stack) {
          debugPrint('Season line fill failed: $e\n$stack');
          throw StateError(
            '${l10n.seasonProgrammesFillFailed} '
            '${CloudFunctionManager.callableError(e)}',
          );
        }
      },
    );
    if (mounted && (saved || savedConfig)) await _load();
  }

  Future<void> _fillNow({String? postTagId}) async {
    final season = _season;
    final l10n = AppLocalizations.of(context)!;
    if (season == null) return;
    final filled = await DialogManager.runWithProgressDialog(
      context: context,
      title: l10n.seasonProgrammesFilling,
      errorDescription: (error) => error is StateError
          ? error.message
          : CloudFunctionManager.callableError(error),
      action: () => CloudFunctionManager().fillSeasonProgrammeNow(
        seasonId: season.id,
        postTagId: postTagId,
      ),
    );
    if (filled && mounted) await _load();
  }

  Future<void> _setEnabled(SeasonProgrammeLine line, bool enabled) async {
    final season = _season;
    final l10n = AppLocalizations.of(context)!;
    if (season == null) return;
    if (enabled && !line.hasEventTypePost) {
      final seasonPostId = season.seasonPostId;
      if (seasonPostId == null) {
        DialogManager.showSnackBar(
          context: context,
          message: l10n.seasonProgrammesNeedSeasonPost,
          isError: true,
        );
        return;
      }
      final appContext = Provider.of<AppContext>(context, listen: false);
      await _persist((_) async {
        final eventTypeId = await SeasonProgrammePosts.createEventType(
          appContext: appContext,
          authorUserId: widget.authorUserId,
          line: line,
          seasonPostId: seasonPostId,
          fallbackLocation: season.location,
          tags: widget.tags,
          templates: widget.templates,
        );
        line.setEventTypePostId(eventTypeId);
        line.setEnabled(true);
      }, fillPostTagId: line.postTagId);
      return;
    }
    await _persist((_) async {
      line.setEnabled(enabled);
    }, fillPostTagId: enabled ? line.postTagId : null);
  }

  Future<List<EventHead>?> _eventTypeCandidates(String? seasonPostId) async {
    if (seasonPostId == null || seasonPostId.isEmpty) return null;
    try {
      return await SeasonProgrammePosts.attachCandidates(seasonPostId);
    } catch (e, stack) {
      debugPrint('Failed to load event-type posts: $e\n$stack');
      return const [];
    }
  }

  Future<void> _ensureEventType({
    required SeasonProgramme season,
    required SeasonProgrammeLine line,
    required bool create,
  }) async {
    final l10n = AppLocalizations.of(context)!;
    final seasonPostId = season.seasonPostId;
    if (seasonPostId == null) {
      throw StateError(l10n.seasonProgrammesNeedSeasonPost);
    }
    if (line.hasEventTypePost && !create) {
      final refusal = await SeasonProgrammePosts.refusalFor(
        postId: line.eventTypePostId!,
        requiredParentId: seasonPostId,
      );
      final message = seasonAttachMessage(l10n, refusal, eventType: true);
      if (message != null) throw StateError(message);
      return;
    }
    final appContext = Provider.of<AppContext>(context, listen: false);
    final eventTypeId = await SeasonProgrammePosts.createEventType(
      appContext: appContext,
      authorUserId: widget.authorUserId,
      line: line,
      seasonPostId: seasonPostId,
      fallbackLocation: season.location,
      tags: widget.tags,
      templates: widget.templates,
    );
    line.setEventTypePostId(eventTypeId);
  }

  Future<void> _editSeason() async {
    final season = _season;
    if (season == null) return;
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => SeasonProgrammeEditPage(
          season: season,
          authorUserId: widget.authorUserId,
        ),
      ),
    );
    if (changed == true && mounted) await _load();
  }

  Future<void> _editLine(int index) async {
    final season = _season;
    if (season == null) return;
    final existing = season.lines[index];
    final taken = {
      for (final line in season.lines)
        if (line.postTagId != existing.postTagId) line.postTagId,
    };
    final l10n = AppLocalizations.of(context)!;
    final candidates = await _eventTypeCandidates(season.seasonPostId);
    if (!mounted) return;
    final edited = await Navigator.push<SeasonProgrammeLine>(
      context,
      MaterialPageRoute(
        builder: (_) => SeasonProgrammeLinePage(
          locationName: season.location,
          tags: widget.tags,
          templates: widget.templates,
          takenTagIds: taken,
          enabledLabel: l10n.seasonProgrammesCreatingDates,
          existing: existing,
          lockTag: existing.hasEventTypePost,
          eventTypeCandidates: candidates,
        ),
      ),
    );
    if (edited == null || !mounted) return;
    final becameEnabled = edited.enabled && !existing.enabled;
    await _persist((current) async {
      final replacing = existing.hasEventTypePost && !edited.hasEventTypePost;
      if (edited.hasEventTypePost || edited.enabled || replacing) {
        await _ensureEventType(
          season: current,
          line: edited,
          create: !edited.hasEventTypePost,
        );
      }
      final next = List<SeasonProgrammeLine>.from(current.lines);
      next[index] = edited;
      current.setLines(next);
    }, fillPostTagId: becameEnabled ? edited.postTagId : null);
  }

  Future<void> _addLine() async {
    final season = _season;
    final l10n = AppLocalizations.of(context)!;
    if (season == null) return;
    final seasonPostId = season.seasonPostId;
    if (seasonPostId == null) {
      DialogManager.showSnackBar(
        context: context,
        message: l10n.seasonProgrammesNeedSeasonPost,
        isError: true,
      );
      return;
    }
    final taken = {for (final line in season.lines) line.postTagId};
    final candidates = await _eventTypeCandidates(seasonPostId);
    if (!mounted) return;
    final created = await Navigator.push<SeasonProgrammeLine>(
      context,
      MaterialPageRoute(
        builder: (_) => SeasonProgrammeLinePage(
          locationName: season.location,
          tags: widget.tags,
          templates: widget.templates,
          takenTagIds: taken,
          enabledLabel: l10n.seasonProgrammesCreatingDates,
          eventTypeCandidates: candidates,
        ),
      ),
    );
    if (created == null || !mounted) return;
    await _persist((current) async {
      created.setEnabled(true);
      await _ensureEventType(
        season: current,
        line: created,
        create: !created.hasEventTypePost,
      );
      current.setLines([...current.lines, created]);
    }, fillPostTagId: created.postTagId);
  }

  Future<void> _remove(int index) async {
    final season = _season;
    final l10n = AppLocalizations.of(context)!;
    if (season == null) return;
    if (season.lines[index].hasEventTypePost) {
      DialogManager.showSnackBar(
        context: context,
        message: l10n.seasonProgrammesRemoveBlocked,
        isError: true,
      );
      return;
    }
    await _persist((current) async {
      current.setLines([
        for (var i = 0; i < current.lines.length; i++)
          if (i != index) current.lines[i],
      ]);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    final season = _season;
    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        title: Text(
          season == null || season.title.isEmpty
              ? l10n.seasonProgrammesTitle
              : season.title,
        ),
        backgroundColor: colorScheme.surface,
        surfaceTintColor: colorScheme.surfaceTint,
      ),
      body: ResponsiveContent(
        narrowPadding: 16,
        child: _body(l10n, season),
      ),
    );
  }

  Widget _body(AppLocalizations l10n, SeasonProgramme? season) {
    if (_loading) {
      return LoadProgressBody(
        message: l10n.seasonProgrammesLoading,
        completedSteps: 0,
        totalSteps: 1,
      );
    }
    if (_error != null || season == null) {
      return LoadProgressBody(
        message: l10n.seasonProgrammesLoading,
        completedSteps: 0,
        totalSteps: 1,
        error: _error ?? l10n.seasonProgrammesLoadFailed,
        onRetry: _load,
        errorTitle: l10n.seasonProgrammesLoadFailed,
      );
    }
    final range = season.hasBounds
        ? '${_dates.format(season.startDate!)} – ${_dates.format(season.endDate!)}'
        : '';
    return ListView(
      padding: const EdgeInsets.fromLTRB(0, 16, 0, 32),
      children: [
        if (range.isNotEmpty) Text(range),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: _editSeason,
          icon: const Icon(Icons.tune),
          label: Text(l10n.seasonProgrammesEditSeason),
        ),
        const SizedBox(height: 8),
        FilledButton.tonalIcon(
          onPressed: () => _fillNow(),
          icon: const Icon(Icons.event_available_outlined),
          label: Text(l10n.seasonProgrammesFillNowButton),
        ),
        if (season.lastError != null) ...[
          const SizedBox(height: 8),
          Text(l10n.seasonProgrammesLastError(season.lastError!)),
        ],
        const SizedBox(height: 12),
        Text(l10n.seasonProgrammesDisableHelp),
        const SizedBox(height: 12),
        for (var index = 0; index < season.lines.length; index++) ...[
          SeasonServiceCard(
            title: seasonTagName(widget.tags, season.lines[index].postTagId),
            subtitle: seasonLineSummary(
              l10n: l10n,
              line: season.lines[index],
              tags: widget.tags,
              templates: widget.templates,
              weeksLabel: l10n.seasonProgrammesWeeksValue(
                season.lines[index].horizonWeeks,
              ),
            ),
            enabled: season.lines[index].enabled,
            editTooltip: l10n.seasonProgrammesEditService,
            removeLabel: season.lines[index].hasEventTypePost
                ? null
                : l10n.seasonProgrammesRemove,
            onEdit: () => _editLine(index),
            onRemove: () => _remove(index),
            onEnabled: (enabled) => _setEnabled(season.lines[index], enabled),
          ),
          const SizedBox(height: 12),
        ],
        OutlinedButton.icon(
          onPressed: _addLine,
          icon: const Icon(Icons.add),
          label: Text(l10n.seasonProgrammesAddService),
        ),
      ],
    );
  }
}
