import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../firebase/db_managers/event_db_manager.dart';
import '../../../firebase/db_managers/season_programme_db_manager.dart';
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
import 'season_programme_fields.dart';
import 'season_programme_line_page.dart';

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
  String? _yearId;
  DateTime? _start;
  DateTime? _end;
  late List<SeasonProgrammeLine> _lines;

  @override
  void initState() {
    super.initState();
    _lines = [
      for (final line in widget.package.lines)
        SeasonProgrammeLine(
          postTagId: line.postTagId,
          dayTemplateId: line.dayTemplateId,
          daysOfWeek: line.daysOfWeek,
          horizonWeeks: line.horizonWeeks,
          enabled: line.enabled,
        ),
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
      final metadata = await EventSupplementalDBManager(rootId).fetchMetadata();
      final heads = await EventHeadDBManager()
          .fetchExistingHeadsFromList(metadata.childrenPostIDs);
      final years = heads.where((head) => head.isPeriodParent).toList()
        ..sort((a, b) => a.title.compareTo(b.title));
      if (!mounted) return;
      setState(() {
        _years = years;
        _loading = false;
      });
    } catch (e, stack) {
      debugPrint('Failed to load year posts: $e\n$stack');
      if (!mounted) return;
      setState(() {
        _error = e;
        _loading = false;
      });
    }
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
  }

  Future<void> _addLine() async {
    final line = await _openLine();
    if (line == null || !mounted) return;
    setState(() {
      _lines = [..._lines, line];
      _dirty = true;
    });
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
        ),
      ),
    );
  }

  String? _validationMessage(AppLocalizations l10n) {
    if (_title.text.trim().isEmpty) return l10n.seasonProgrammesNeedTitle;
    if (_yearId == null || _yearId!.isEmpty)
      return l10n.seasonProgrammesNeedYear;
    if (_start == null || _end == null) return l10n.seasonProgrammesChooseDate;
    if (_end!.isBefore(_start!)) return l10n.seasonProgrammesBadDates;
    if (!_lines.any((line) => line.enabled)) {
      return l10n.seasonProgrammesNeedService;
    }
    return null;
  }

  Future<void> _create() async {
    final l10n = AppLocalizations.of(context)!;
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
      title: l10n.seasonProgrammesCreating,
      errorDescription: (error) => error is StateError
          ? error.message
          : l10n.seasonProgrammesCreateFailed,
      action: () => _write(appContext, l10n.seasonProgrammesOverlap),
    );
    if (saved && mounted) _pop(true);
  }

  Future<void> _write(AppContext appContext, String overlapMessage) async {
    final existing = await _db.fetchForLocation(widget.package.id);
    final draft = _draft(seasonPostId: null);
    for (final other in existing) {
      if (draft.overlaps(other)) throw StateError(overlapMessage);
    }

    String? seasonPostId;
    try {
      seasonPostId = await SeasonProgrammePosts.createContainer(
        appContext: appContext,
        authorUserId: widget.authorUserId,
        title: _title.text.trim(),
        location: widget.package.location,
        parentId: _yearId,
      );
      for (final line in _lines) {
        if (!line.enabled) continue;
        final eventTypeId = await SeasonProgrammePosts.createEventType(
          appContext: appContext,
          authorUserId: widget.authorUserId,
          line: line,
          seasonPostId: seasonPostId,
          fallbackLocation: widget.package.location,
          tags: widget.tags,
          templates: widget.templates,
        );
        line.setEventTypePostId(eventTypeId);
      }
      await _db.create(_draft(seasonPostId: seasonPostId));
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
                          Text(l10n.seasonProgrammesNoYears)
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
                          DropdownButtonFormField<String>(
                            key: ValueKey('year-$yearValue'),
                            initialValue: yearValue,
                            decoration: seasonFieldDecoration(
                              l10n.seasonProgrammesYear,
                              icon: Icons.calendar_view_month_outlined,
                            ),
                            items: [
                              for (final year in _years)
                                DropdownMenuItem(
                                  value: year.id,
                                  child: Text(
                                    year.title.trim().isEmpty
                                        ? year.id
                                        : year.title,
                                  ),
                                ),
                            ],
                            onChanged: (value) => setState(() {
                              _yearId = value;
                              _dirty = true;
                            }),
                          ),
                          const SizedBox(height: 16),
                          _DateButton(
                            label: l10n.seasonProgrammesStart,
                            value: _start == null
                                ? l10n.seasonProgrammesChooseDate
                                : _dates.format(_start!),
                            onPressed: () => _pickDate(start: true),
                          ),
                          const SizedBox(height: 12),
                          _DateButton(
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
                                line: _lines[index],
                                tags: widget.tags,
                                templates: widget.templates,
                                weeksLabel: l10n.seasonProgrammesWeeksValue(
                                  _lines[index].horizonWeeks,
                                ),
                              ),
                              enabled: _lines[index].enabled,
                              editTooltip: l10n.seasonProgrammesEditService,
                              removeLabel: _lines[index].hasEventTypePost
                                  ? null
                                  : l10n.seasonProgrammesRemove,
                              onEdit: () => _editLine(index),
                              onRemove: _lines[index].hasEventTypePost
                                  ? null
                                  : () => setState(() {
                                        _lines = [
                                          for (var i = 0;
                                              i < _lines.length;
                                              i++)
                                            if (i != index) _lines[i],
                                        ];
                                        _dirty = true;
                                      }),
                              onEnabled: (enabled) => setState(() {
                                _lines[index].setEnabled(enabled);
                                _dirty = true;
                              }),
                            ),
                            const SizedBox(height: 12),
                          ],
                          OutlinedButton.icon(
                            onPressed: _addLine,
                            icon: const Icon(Icons.add),
                            label: Text(l10n.seasonProgrammesAddService),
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

class _DateButton extends StatelessWidget {
  const _DateButton({
    required this.label,
    required this.value,
    required this.onPressed,
  });

  final String label;
  final String value;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: onPressed,
      child: Align(
        alignment: Alignment.centerLeft,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: Theme.of(context).textTheme.labelLarge),
              Text(value),
            ],
          ),
        ),
      ),
    );
  }
}
