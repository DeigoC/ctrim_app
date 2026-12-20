import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../firebase/db_managers/event_db_manager.dart';
import '../../../firebase/db_managers/season_programme_db_manager.dart';
import '../../../models/event/event_head.dart';
import '../../../models/season_programme.dart';
import '../../../src/localization/app_localizations.dart';
import '../../../utility/app_context.dart';
import '../../../utility/dialog_manager.dart';
import '../../../utility/season_programme_posts.dart';
import '../../../utility/season_programme_wiring.dart';
import '../../../widgets/common/load_progress_body.dart';
import '../../../widgets/responsive_content.dart';
import 'season_programme_fields.dart';
import '../../../utility/load_error_guidance.dart';

/// Power-user edit of one season's posts, year, and dates.
///
/// Lines stay on the detail page. Changing the season post does not move
/// those lines or their dated children.
class SeasonProgrammeEditPage extends StatefulWidget {
  const SeasonProgrammeEditPage({
    super.key,
    required this.season,
    required this.authorUserId,
  });

  final SeasonProgramme season;
  final String authorUserId;

  @override
  State<SeasonProgrammeEditPage> createState() =>
      _SeasonProgrammeEditPageState();
}

class _SeasonProgrammeEditPageState extends State<SeasonProgrammeEditPage> {
  final SeasonProgrammeDBManager _db = SeasonProgrammeDBManager();
  final TextEditingController _title = TextEditingController();
  final DateFormat _dates = DateFormat.yMMMd();

  bool _loading = true;
  bool _dirty = false;
  bool _allowPop = false;
  Object? _error;
  List<EventHead> _roots = const [];
  List<EventHead> _years = const [];
  List<EventHead> _seasonCandidates = const [];
  String? _rootId;
  String? _yearId;
  String? _seasonPostId;
  String? _autoTitle;
  SeasonPostChoice _choice = SeasonPostChoice.keep;
  DateTime? _start;
  DateTime? _end;

  @override
  void initState() {
    super.initState();
    final season = widget.season;
    _title.text = season.title;
    _rootId = season.locationRootPostId;
    _yearId = season.yearPostId.isEmpty ? null : season.yearPostId;
    _seasonPostId = season.seasonPostId;
    _start = season.startDate;
    _end = season.endDate;
    _choice = season.seasonPostId == null
        ? SeasonPostChoice.create
        : SeasonPostChoice.keep;
    _load();
  }

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final roots =
          await EventHeadDBManager().fetchPeriodParentHeads(limit: 200);
      roots.sort((a, b) => a.title.compareTo(b.title));
      final years = await _yearsFor(_rootId);
      final candidates = await _candidatesFor(_yearId);
      if (!mounted) return;
      setState(() {
        _roots = roots;
        _years = years;
        _seasonCandidates = candidates;
        _loading = false;
      });
      _noteCurrentTitle();
    } catch (e, stack) {
      debugPrint('Failed to load season wiring: $e\n$stack');
      if (!mounted) return;
      setState(() {
        _error = LoadFailure.capture(e, stack);
        _loading = false;
      });
    }
  }

  Future<List<EventHead>> _yearsFor(String? rootId) async {
    if (rootId == null || rootId.isEmpty) return const [];
    final heads = await SeasonProgrammePosts.childHeads(rootId);
    return heads.where((head) => head.isPeriodParent).toList();
  }

  Future<List<EventHead>> _candidatesFor(String? yearId) async {
    if (yearId == null || yearId.isEmpty) return const [];
    return SeasonProgrammePosts.attachCandidates(yearId);
  }

  void _noteCurrentTitle() {
    final currentId = widget.season.seasonPostId;
    if (currentId == null) return;
    for (final head in _seasonCandidates) {
      if (head.id != currentId) continue;
      final postTitle = head.title.trim();
      final next = SeasonProgrammeWiring.titleDenormIfStale(
        registryTitle: _title.text,
        postTitle: postTitle,
      );
      if (next != null) {
        _title.text = next;
        widget.season.setTitle(next);
        _persistTitleDenorm();
      }
      final registry = _title.text.trim();
      _autoTitle = registry.isEmpty || registry == postTitle ? postTitle : null;
      return;
    }
  }

  Future<void> _persistTitleDenorm() async {
    try {
      await _db.updateConfig(widget.season);
    } catch (e, stack) {
      debugPrint('Season title denorm refresh failed: $e\n$stack');
    }
  }

  Future<void> _onRoot(String? rootId) async {
    setState(() {
      _rootId = rootId;
      _yearId = null;
      _seasonCandidates = const [];
      _years = const [];
      _dirty = true;
    });
    try {
      final years = await _yearsFor(rootId);
      if (!mounted || _rootId != rootId) return;
      setState(() => _years = years);
    } catch (e, stack) {
      debugPrint('Failed to load year posts: $e\n$stack');
    }
  }

  Future<void> _onYear(String? yearId) async {
    setState(() {
      _yearId = yearId;
      _seasonCandidates = const [];
      _dirty = true;
      if (_choice == SeasonPostChoice.attach) _seasonPostId = null;
    });
    try {
      final candidates = await _candidatesFor(yearId);
      if (!mounted || _yearId != yearId) return;
      setState(() => _seasonCandidates = candidates);
    } catch (e, stack) {
      debugPrint('Failed to load season posts: $e\n$stack');
    }
  }

  void _onChoice(SeasonPostChoice choice) {
    setState(() {
      _choice = choice;
      _dirty = true;
      if (choice == SeasonPostChoice.keep) {
        _seasonPostId = widget.season.seasonPostId;
      } else if (choice == SeasonPostChoice.create) {
        _seasonPostId = null;
      } else {
        final current = widget.season.seasonPostId;
        final known = _seasonCandidates.any((head) => head.id == current);
        _seasonPostId = known ? current : _seasonPostId;
      }
    });
  }

  void _onSeasonPost(String? postId) {
    EventHead? head;
    for (final candidate in _seasonCandidates) {
      if (candidate.id == postId) head = candidate;
    }
    setState(() {
      _seasonPostId = postId;
      _dirty = true;
      if (head == null) return;
      final next = SeasonProgrammeWiring.titleAfterAttach(
        typedTitle: _title.text,
        postTitle: head.title,
        previousAutoTitle: _autoTitle,
      );
      _autoTitle = head.title.trim();
      if (next != _title.text) _title.text = next;
    });
  }

  Future<void> _pickDate({required bool start}) async {
    final current = start ? _start : _end;
    final picked = await showDatePicker(
      context: context,
      initialDate: current ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked == null || !mounted) return;
    setState(() {
      final day = DateTime(picked.year, picked.month, picked.day);
      if (start) {
        _start = day;
      } else {
        _end = day;
      }
      _dirty = true;
    });
  }

  String? _validationMessage(AppLocalizations l10n) {
    if (_rootId == null || _rootId!.isEmpty) {
      return l10n.seasonProgrammesNeedRoot;
    }
    if (_yearId == null || _yearId!.isEmpty) {
      return l10n.seasonProgrammesNeedYear;
    }
    if (_choice == SeasonPostChoice.attach &&
        (_seasonPostId == null || _seasonPostId!.isEmpty)) {
      return l10n.seasonProgrammesNeedSeasonPost;
    }
    if (_choice == SeasonPostChoice.keep &&
        widget.season.seasonPostId == null) {
      return l10n.seasonProgrammesNeedSeasonPost;
    }
    if (_title.text.trim().isEmpty) return l10n.seasonProgrammesNeedTitle;
    if (_start == null || _end == null) return l10n.seasonProgrammesChooseDate;
    if (_end!.isBefore(_start!)) return l10n.seasonProgrammesBadDates;
    return null;
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context)!;
    if (_choice == SeasonPostChoice.attach && _title.text.trim().isEmpty) {
      for (final candidate in _seasonCandidates) {
        if (candidate.id != _seasonPostId) continue;
        final title = candidate.title.trim();
        if (title.isEmpty) break;
        _title.text = title;
        _autoTitle = title;
        break;
      }
    }
    final message = _validationMessage(l10n);
    if (message != null) {
      DialogManager.showSnackBar(
        context: context,
        message: message,
        isError: true,
      );
      return;
    }
    final appContext = Provider.of<AppContext>(context, listen: false);
    final saved = await DialogManager.runWithProgressDialog(
      context: context,
      title: l10n.seasonProgrammesSaving,
      errorDescription: (error) =>
          error is StateError ? error.message : l10n.seasonProgrammesSaveFailed,
      action: () => _write(appContext, l10n),
    );
    if (saved && mounted) _pop(true);
  }

  Future<void> _write(AppContext appContext, AppLocalizations l10n) async {
    final season = widget.season;
    final others = await _db.fetchForLocation(season.locationId);
    final probe = _copy();
    for (final other in others) {
      if (other.id == season.id) continue;
      if (probe.overlaps(other)) throw StateError(l10n.seasonProgrammesOverlap);
    }

    var seasonPostId = season.seasonPostId;
    if (_choice == SeasonPostChoice.attach) {
      final refusal = await SeasonProgrammePosts.refusalFor(
        postId: _seasonPostId!,
        requiredParentId: _yearId!,
      );
      final refused = seasonAttachMessage(l10n, refusal, eventType: false);
      if (refused != null) throw StateError(refused);
      seasonPostId = _seasonPostId;
    } else if (_choice == SeasonPostChoice.keep) {
      final current = season.seasonPostId;
      if (current != null) {
        final refusal = await SeasonProgrammePosts.refusalFor(
          postId: current,
          requiredParentId: _yearId!,
        );
        final refused = seasonAttachMessage(l10n, refusal, eventType: false);
        if (refused != null) throw StateError(refused);
      }
    } else {
      seasonPostId = await SeasonProgrammePosts.createContainer(
        appContext: appContext,
        authorUserId: widget.authorUserId,
        title: _title.text.trim(),
        location: season.location,
        parentId: _yearId,
      );
    }

    var title = _title.text.trim();
    if (_choice == SeasonPostChoice.attach &&
        seasonPostId != season.seasonPostId) {
      EventHead? head;
      for (final candidate in _seasonCandidates) {
        if (candidate.id == seasonPostId) head = candidate;
      }
      if (head != null) {
        title = SeasonProgrammeWiring.titleAfterAttach(
          typedTitle: title,
          postTitle: head.title,
          previousAutoTitle: _autoTitle,
        );
      }
    }

    if (_choice != SeasonPostChoice.create &&
        seasonPostId != null &&
        seasonPostId.isNotEmpty) {
      await SeasonProgrammePosts.syncSeasonPostTitle(
        postId: seasonPostId,
        title: title,
        appContext: appContext,
      );
    }

    await _db.updateConfig(
      SeasonProgramme(
        id: season.id,
        location: season.location,
        locationId: season.locationId,
        locationRootPostId: _rootId,
        title: title,
        yearPostId: _yearId ?? '',
        seasonPostId: seasonPostId,
        startDate: _start,
        endDate: _end,
        maintainerUserId: widget.authorUserId,
        lines: [for (final line in season.lines) line.copy()],
      ),
    );
  }

  SeasonProgramme _copy() {
    final season = widget.season;
    return SeasonProgramme(
      id: season.id,
      location: season.location,
      locationId: season.locationId,
      locationRootPostId: _rootId,
      title: _title.text.trim(),
      yearPostId: _yearId ?? '',
      seasonPostId: _choice == SeasonPostChoice.keep
          ? season.seasonPostId
          : _seasonPostId,
      startDate: _start,
      endDate: _end,
      maintainerUserId: widget.authorUserId,
      lines: season.lines,
    );
  }

  void _pop(bool changed) {
    setState(() => _allowPop = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Navigator.of(context).pop(changed);
    });
  }

  Future<void> _maybePop() async {
    if (!_dirty) {
      _pop(false);
      return;
    }
    final discard = await DialogManager.discardChanges(context: context);
    if (discard && mounted) _pop(false);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    final moving = _choice == SeasonPostChoice.create ||
        (_choice == SeasonPostChoice.attach &&
            _seasonPostId != widget.season.seasonPostId);
    return PopScope(
      canPop: _allowPop,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        _maybePop();
      },
      child: Scaffold(
        backgroundColor: colorScheme.surface,
        appBar: AppBar(
          title: Text(l10n.seasonProgrammesEditSeason),
          backgroundColor: colorScheme.surface,
          surfaceTintColor: colorScheme.surfaceTint,
        ),
        body: ResponsiveContent(
          narrowPadding: 16,
          child: _loading
              ? LoadProgressBody(
                  message: l10n.seasonProgrammesLoading,
                  completedSteps: 0,
                  totalSteps: 1,
                )
              : _error != null
                  ? LoadProgressBody(
                      message: l10n.seasonProgrammesLoading,
                      completedSteps: 0,
                      totalSteps: 1,
                      error: _error,
                      onRetry: _load,
                      errorTitle: l10n.seasonProgrammesLoadFailed,
                    )
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(0, 16, 0, 32),
                      children: [
                        if (_roots.isEmpty)
                          SeasonProgrammeEmpty(
                            icon: Icons.account_tree_outlined,
                            title: l10n.seasonProgrammesMissingRootChoiceTitle,
                            body: l10n.seasonProgrammesMissingRootChoiceBody,
                          )
                        else
                          SeasonHeadDropdown(
                            label: l10n.seasonProgrammesRootPost,
                            helper: l10n.seasonProgrammesRootHelp,
                            heads: _roots,
                            value: _rootId,
                            onChanged: (value) {
                              _onRoot(value);
                            },
                          ),
                        const SizedBox(height: 16),
                        if (_roots.isNotEmpty && _years.isEmpty)
                          SeasonProgrammeEmpty(
                            icon: Icons.calendar_view_month_outlined,
                            title: l10n.seasonProgrammesMissingYearTitle,
                            body: l10n.seasonProgrammesMissingYearBody,
                          )
                        else if (_years.isNotEmpty)
                          SeasonHeadDropdown(
                            label: l10n.seasonProgrammesYear,
                            heads: _years,
                            value: _yearId,
                            icon: Icons.calendar_view_month_outlined,
                            onChanged: (value) {
                              _onYear(value);
                            },
                          ),
                        if (_roots.isNotEmpty && _years.isNotEmpty) ...[
                          const SizedBox(height: 20),
                          Text(
                            l10n.seasonProgrammesSeasonPost,
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                          const SizedBox(height: 8),
                          SeasonCreateOrAttach(
                            keep: _choice == SeasonPostChoice.keep,
                            attach: _choice == SeasonPostChoice.attach,
                            keepLabel: widget.season.seasonPostId == null
                                ? null
                                : l10n.seasonProgrammesKeepSeasonPost,
                            createLabel: l10n.seasonProgrammesCreatePost,
                            attachLabel: l10n.seasonProgrammesAttachPost,
                            onChanged: _onChoice,
                          ),
                          if (_choice == SeasonPostChoice.attach) ...[
                            const SizedBox(height: 12),
                            Text(l10n.seasonProgrammesAttachKeepsChildren),
                            const SizedBox(height: 12),
                            if (_seasonCandidates.isEmpty)
                              Text(l10n.seasonProgrammesNoSeasonChildren)
                            else
                              SeasonHeadDropdown(
                                label: l10n.seasonProgrammesSeasonPost,
                                heads: _seasonCandidates,
                                value: _seasonPostId,
                                onChanged: _onSeasonPost,
                              ),
                          ],
                          if (moving) ...[
                            const SizedBox(height: 12),
                            Text(l10n.seasonProgrammesSeasonMoved),
                          ],
                          const SizedBox(height: 16),
                          TextField(
                            controller: _title,
                            textCapitalization: TextCapitalization.sentences,
                            decoration: seasonFieldDecoration(
                              l10n.seasonProgrammesSeasonTitle,
                              icon: Icons.title,
                            ),
                            onChanged: (_) => _dirty = true,
                          ),
                          const SizedBox(height: 16),
                          SeasonDateButton(
                            label: l10n.seasonProgrammesStart,
                            value: _start == null
                                ? l10n.seasonProgrammesChooseDate
                                : _dates.format(_start!),
                            onPressed: () => _pickDate(start: true),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            l10n.seasonProgrammesWinterHelp,
                            style: Theme.of(context)
                                .textTheme
                                .bodyMedium
                                ?.copyWith(color: colorScheme.onSurfaceVariant),
                          ),
                          const SizedBox(height: 12),
                          SeasonDateButton(
                            label: l10n.seasonProgrammesEnd,
                            value: _end == null
                                ? l10n.seasonProgrammesChooseDate
                                : _dates.format(_end!),
                            onPressed: () => _pickDate(start: false),
                          ),
                          const SizedBox(height: 20),
                          FilledButton(
                            onPressed: _save,
                            child: Text(l10n.seasonProgrammesSaveSeason),
                          ),
                        ],
                      ],
                    ),
        ),
      ),
    );
  }
}
