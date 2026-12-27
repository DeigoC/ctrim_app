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
import '../../../utility/notifications/london_time.dart';
import '../../../utility/season_fill_planner.dart';
import '../../../utility/season_programme_posts.dart';
import '../../../utility/season_programme_wiring.dart';
import '../../../widgets/common/load_progress_body.dart';
import '../../../widgets/responsive_content.dart';
import 'season_programme_fields.dart';
import 'season_programme_line_page.dart';
import '../../../utility/load_error_guidance.dart';

class SeasonProgrammeWizardPage extends StatefulWidget {
  const SeasonProgrammeWizardPage({
    super.key,
    required this.package,
    required this.tags,
    required this.templates,
    required this.authorUserId,
  });

  final SeasonProgrammePackage package;
  final List<PostTag> tags;
  final List<PostTemplate> templates;
  final String authorUserId;

  @override
  State<SeasonProgrammeWizardPage> createState() =>
      _SeasonProgrammeWizardPageState();
}

class _SeasonProgrammeWizardPageState extends State<SeasonProgrammeWizardPage> {
  final SeasonProgrammeDBManager _db = SeasonProgrammeDBManager();
  final TextEditingController _title = TextEditingController();
  final DateFormat _dates = DateFormat.yMMMd();

  bool _loading = true;
  bool _dirty = false;
  bool _allowPop = false;
  Object? _error;
  List<EventHead> _years = const [];
  List<EventHead> _seasonCandidates = const [];
  List<EventHead> _eventTypes = const [];
  String? _yearId;
  String? _seasonPostId;
  String? _autoTitle;
  bool _attachSeason = false;
  DateTime? _start;
  DateTime? _end;
  bool _fillNow = false;
  bool _fillNowTouched = false;
  late List<SeasonProgrammeLine> _lines;

  @override
  void initState() {
    super.initState();
    _lines = [
      for (final line in widget.package.lines)
        line.copy(includeEventTypePost: false),
    ];
    _loadYears();
  }

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  Future<void> _loadYears() async {
    final rootId = widget.package.locationRootPostId;
    if (rootId == null || rootId.isEmpty) {
      setState(() => _loading = false);
      return;
    }
    try {
      final heads = await SeasonProgrammePosts.childHeads(rootId);
      final years = heads.where((head) => head.isPeriodParent).toList();
      if (!mounted) return;
      setState(() {
        _years = years;
        _loading = false;
      });
    } catch (e, stack) {
      debugPrint('Failed to load year posts: $e\n$stack');
      if (!mounted) return;
      setState(() {
        _error = LoadFailure.capture(e, stack);
        _loading = false;
      });
    }
  }

  Future<void> _loadSeasonCandidates(String yearId) async {
    try {
      final candidates = await SeasonProgrammePosts.attachCandidates(yearId);
      if (!mounted || _yearId != yearId) return;
      setState(() => _seasonCandidates = candidates);
    } catch (e, stack) {
      debugPrint('Failed to load season posts: $e\n$stack');
    }
  }

  Future<void> _loadEventTypes(String seasonPostId) async {
    try {
      final heads = await SeasonProgrammePosts.attachCandidates(seasonPostId);
      if (!mounted || _seasonPostId != seasonPostId) return;
      setState(() {
        _eventTypes = heads;
        final ids = heads.map((head) => head.id).toSet();
        for (final line in _lines) {
          final id = line.eventTypePostId;
          if (id != null && !ids.contains(id)) line.setEventTypePostId(null);
        }
      });
      await _syncFillNowDefault();
    } catch (e, stack) {
      debugPrint('Failed to load event-type posts: $e\n$stack');
    }
  }

  DateTime _londonToday() {
    final wall = LondonTime.wall(DateTime.now());
    return DateTime(wall.year, wall.month, wall.day);
  }

  DateTime? _londonDay(DateTime? value) {
    if (value == null) return null;
    final wall = LondonTime.wall(value);
    return DateTime(wall.year, wall.month, wall.day);
  }

  Future<Map<String, List<DateTime>>> _existingDatesForAttachedLines() async {
    final found = <String, List<DateTime>>{};
    for (final line in _lines) {
      final id = line.eventTypePostId;
      if (id == null || id.isEmpty || found.containsKey(id)) continue;
      try {
        final heads = await SeasonProgrammePosts.childHeads(id);
        found[id] = [
          for (final head in heads)
            if (_londonDay(head.eventDate) case final day?) day,
        ];
      } catch (e, stack) {
        debugPrint('Failed to load attached dates: $e\n$stack');
        found[id] = const [];
      }
    }
    return found;
  }

  Future<void> _syncFillNowDefault() async {
    if (_fillNowTouched) return;
    final existing = await _existingDatesForAttachedLines();
    if (!mounted || _fillNowTouched) return;
    final wouldCreate = SeasonFillPlanner.fillNowWouldCreate(
      lines: _lines,
      seasonStart: _start,
      seasonEnd: _end,
      today: _londonToday(),
      existingDatesByEventType: existing,
      requireEventTypePost: false,
    );
    setState(() => _fillNow = wouldCreate);
  }

  void _setSeasonChoice(SeasonPostChoice choice) {
    final attach = choice == SeasonPostChoice.attach;
    setState(() {
      _attachSeason = attach;
      _dirty = true;
      if (!attach) {
        _seasonPostId = null;
        _eventTypes = const [];
        for (final line in _lines) {
          line.setEventTypePostId(null);
        }
      }
    });
    final yearId = _yearId;
    if (attach && yearId != null) _loadSeasonCandidates(yearId);
    // Event-type links may have been cleared; recompute before a season is picked.
    _syncFillNowDefault();
  }

  void _onYear(String? yearId) {
    setState(() {
      _yearId = yearId;
      _seasonPostId = null;
      _seasonCandidates = const [];
      _eventTypes = const [];
      _dirty = true;
      for (final line in _lines) {
        line.setEventTypePostId(null);
      }
    });
    if (yearId != null && _attachSeason) _loadSeasonCandidates(yearId);
    // Cleared event-type ids; do not wait for the next season attach pick.
    _syncFillNowDefault();
  }

  void _onSeasonPost(String? postId) {
    EventHead? head;
    for (final candidate in _seasonCandidates) {
      if (candidate.id == postId) head = candidate;
    }
    setState(() {
      _seasonPostId = postId;
      _eventTypes = const [];
      _dirty = true;
      if (head != null) {
        final next = SeasonProgrammeWiring.titleAfterAttach(
          typedTitle: _title.text,
          postTitle: head.title,
          previousAutoTitle: _autoTitle,
        );
        _autoTitle = head.title.trim();
        if (next != _title.text) _title.text = next;
      }
    });
    if (postId != null && postId.isNotEmpty) _loadEventTypes(postId);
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
      if (start) {
        _start = DateTime(picked.year, picked.month, picked.day);
      } else {
        _end = DateTime(picked.year, picked.month, picked.day);
      }
      _dirty = true;
    });
    await _syncFillNowDefault();
  }

  Future<void> _addLine() async {
    final line = await _openLine();
    if (line == null || !mounted) return;
    setState(() {
      _lines = [..._lines, line];
      _dirty = true;
    });
    await _syncFillNowDefault();
  }

  Future<void> _editLine(int index) async {
    final line = await _openLine(existing: _lines[index]);
    if (line == null || !mounted) return;
    setState(() {
      final next = List<SeasonProgrammeLine>.from(_lines);
      next[index] = line;
      _lines = next;
      _dirty = true;
    });
    await _syncFillNowDefault();
  }

  Future<SeasonProgrammeLine?> _openLine({SeasonProgrammeLine? existing}) {
    final taken = {
      for (final line in _lines)
        if (line.postTagId != existing?.postTagId) line.postTagId,
    };
    final l10n = AppLocalizations.of(context)!;
    return Navigator.push<SeasonProgrammeLine>(
      context,
      MaterialPageRoute(
        builder: (_) => SeasonProgrammeLinePage(
          locationName: widget.package.location,
          tags: widget.tags,
          templates: widget.templates,
          takenTagIds: taken,
          enabledLabel: l10n.seasonProgrammesCreatingDates,
          existing: existing,
          eventTypeCandidates:
              _attachSeason && _seasonPostId != null ? _eventTypes : null,
        ),
      ),
    );
  }

  String? _validationMessage(AppLocalizations l10n) {
    if (_yearId == null || _yearId!.isEmpty) {
      return l10n.seasonProgrammesNeedYear;
    }
    if (_attachSeason && (_seasonPostId == null || _seasonPostId!.isEmpty)) {
      return l10n.seasonProgrammesNeedSeasonPost;
    }
    if (_title.text.trim().isEmpty) return l10n.seasonProgrammesNeedTitle;
    if (_start == null || _end == null) return l10n.seasonProgrammesChooseDate;
    if (_end!.isBefore(_start!)) return l10n.seasonProgrammesBadDates;
    if (!_lines.any((line) => line.enabled)) {
      return l10n.seasonProgrammesNeedService;
    }
    return null;
  }

  Future<void> _create() async {
    final l10n = AppLocalizations.of(context)!;
    if (_attachSeason && _title.text.trim().isEmpty) {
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
    var created = false;
    final saved = await DialogManager.runWithProgressDialog(
      context: context,
      title: _fillNow
          ? l10n.seasonProgrammesFilling
          : l10n.seasonProgrammesCreating,
      errorDescription: (error) {
        if (error is StateError) return error.message;
        return l10n.seasonProgrammesCreateFailed;
      },
      action: () async {
        final seasonId = await _write(appContext, l10n);
        created = true;
        if (!_fillNow) return;
        try {
          await CloudFunctionManager().fillSeasonProgrammeNow(
            seasonId: seasonId,
          );
        } catch (e, stack) {
          debugPrint('Season fill now failed: $e\n$stack');
          throw StateError(
            '${l10n.seasonProgrammesFillFailed} '
            '${CloudFunctionManager.callableError(e)}',
          );
        }
      },
    );
    if (mounted && (saved || created)) _pop(true);
  }

  Future<String> _write(AppContext appContext, AppLocalizations l10n) async {
    final existing = await _db.fetchForLocation(widget.package.id);
    final draft = _draft(seasonPostId: _attachSeason ? _seasonPostId : null);
    for (final other in existing) {
      if (draft.overlaps(other)) {
        throw StateError(l10n.seasonProgrammesOverlap);
      }
    }

    String? seasonPostId;
    try {
      if (_attachSeason) {
        final refusal = await SeasonProgrammePosts.refusalFor(
          postId: _seasonPostId!,
          requiredParentId: _yearId!,
        );
        final message = seasonAttachMessage(l10n, refusal, eventType: false);
        if (message != null) throw StateError(message);
        seasonPostId = _seasonPostId;
        await SeasonProgrammePosts.syncSeasonPostTitle(
          postId: seasonPostId!,
          title: _title.text.trim(),
          appContext: appContext,
        );
      } else {
        seasonPostId = await SeasonProgrammePosts.createContainer(
          appContext: appContext,
          authorUserId: widget.authorUserId,
          title: _title.text.trim(),
          location: widget.package.location,
          parentId: _yearId,
        );
      }
      final seasonId = seasonPostId;
      if (seasonId == null || seasonId.isEmpty) {
        throw StateError(l10n.seasonProgrammesCreateFailed);
      }
      for (final line in _lines) {
        if (!line.enabled) continue;
        if (line.hasEventTypePost) {
          final refusal = await SeasonProgrammePosts.refusalFor(
            postId: line.eventTypePostId!,
            requiredParentId: seasonId,
          );
          final message = seasonAttachMessage(l10n, refusal, eventType: true);
          if (message != null) throw StateError(message);
          continue;
        }
        final eventTypeId = await SeasonProgrammePosts.createEventType(
          appContext: appContext,
          authorUserId: widget.authorUserId,
          line: line,
          seasonPostId: seasonId,
          fallbackLocation: widget.package.location,
          tags: widget.tags,
          templates: widget.templates,
        );
        line.setEventTypePostId(eventTypeId);
      }
      final stored = await _db.create(_draft(seasonPostId: seasonId));
      return stored.id;
    } catch (e) {
      if (seasonPostId != null) {
        try {
          await _db.create(_draft(seasonPostId: seasonPostId));
        } catch (inner, stack) {
          debugPrint('Season registry recovery failed: $inner\n$stack');
        }
      }
      rethrow;
    }
  }

  SeasonProgramme _draft({required String? seasonPostId}) {
    return SeasonProgramme(
      id: 'draft',
      location: widget.package.location,
      locationId: widget.package.id,
      locationRootPostId: widget.package.locationRootPostId,
      title: _title.text.trim(),
      yearPostId: _yearId ?? '',
      seasonPostId: seasonPostId,
      startDate: _start,
      endDate: _end,
      maintainerUserId: widget.authorUserId,
      lines: _lines,
    );
  }

  void _pop(bool changed) {
    setState(() => _allowPop = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Navigator.of(context).pop(changed);
    });
  }

  Future<void> _maybePop() async {
    if (!_dirty && _title.text.trim().isEmpty) {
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
    final yearValue = _years.any((head) => head.id == _yearId) ? _yearId : null;

    return PopScope(
      canPop: _allowPop,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        _maybePop();
      },
      child: Scaffold(
        backgroundColor: colorScheme.surface,
        appBar: AppBar(
          title: Text(l10n.seasonProgrammesNewSeason),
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
                      onRetry: _loadYears,
                      errorTitle: l10n.seasonProgrammesLoadFailed,
                    )
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(0, 16, 0, 32),
                      children: [
                        if (_years.isEmpty)
                          SeasonProgrammeEmpty(
                            icon: Icons.calendar_view_month_outlined,
                            title: l10n.seasonProgrammesMissingYearTitle,
                            body: l10n.seasonProgrammesMissingYearBody,
                          )
                        else ...[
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
                          SeasonHeadDropdown(
                            label: l10n.seasonProgrammesYear,
                            heads: _years,
                            value: yearValue,
                            icon: Icons.calendar_view_month_outlined,
                            onChanged: _onYear,
                          ),
                          const SizedBox(height: 20),
                          Text(
                            l10n.seasonProgrammesSeasonPost,
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                          const SizedBox(height: 8),
                          SeasonCreateOrAttach(
                            attach: _attachSeason,
                            createLabel: l10n.seasonProgrammesCreatePost,
                            attachLabel: l10n.seasonProgrammesAttachPost,
                            onChanged: _setSeasonChoice,
                          ),
                          if (_attachSeason) ...[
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
                          const SizedBox(height: 24),
                          Text(
                            l10n.seasonProgrammesServices,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 8),
                          Text(l10n.seasonProgrammesDisableHelp),
                          const SizedBox(height: 12),
                          for (var index = 0;
                              index < _lines.length;
                              index++) ...[
                            SeasonServiceCard(
                              title: seasonTagName(
                                widget.tags,
                                _lines[index].postTagId,
                              ),
                              subtitle: seasonLineSummary(
                                l10n: l10n,
                                line: _lines[index],
                                tags: widget.tags,
                                templates: widget.templates,
                                weeksLabel: l10n.seasonProgrammesWeeksValue(
                                  _lines[index].horizonWeeks,
                                ),
                              ),
                              enabled: _lines[index].enabled,
                              editTooltip: l10n.seasonProgrammesEditService,
                              removeLabel: l10n.seasonProgrammesRemove,
                              onEdit: () => _editLine(index),
                              onRemove: () {
                                setState(() {
                                  _lines = [
                                    for (var i = 0; i < _lines.length; i++)
                                      if (i != index) _lines[i],
                                  ];
                                  _dirty = true;
                                });
                                _syncFillNowDefault();
                              },
                              onEnabled: (enabled) {
                                setState(() {
                                  _lines[index].setEnabled(enabled);
                                  _dirty = true;
                                });
                                _syncFillNowDefault();
                              },
                            ),
                            const SizedBox(height: 12),
                          ],
                          OutlinedButton.icon(
                            onPressed: _addLine,
                            icon: const Icon(Icons.add),
                            label: Text(l10n.seasonProgrammesAddService),
                          ),
                          const SizedBox(height: 20),
                          CheckboxListTile(
                            contentPadding: EdgeInsets.zero,
                            value: _fillNow,
                            onChanged: (value) => setState(() {
                              _fillNow = value ?? false;
                              _fillNowTouched = true;
                              _dirty = true;
                            }),
                            title: Text(
                              l10n.seasonProgrammesFillNow(
                                l10n.seasonProgrammesWeeksValue(
                                  SeasonFillPlanner.fillNowHorizonWeeks(_lines),
                                ),
                              ),
                            ),
                            subtitle: Text(l10n.seasonProgrammesFillNowHelp),
                            controlAffinity: ListTileControlAffinity.leading,
                          ),
                          const SizedBox(height: 20),
                          FilledButton(
                            onPressed: _create,
                            child: Text(l10n.seasonProgrammesCreate),
                          ),
                        ],
                      ],
                    ),
        ),
      ),
    );
  }
}
