import 'package:flutter/material.dart';

import '../../../firebase/db_managers/event_db_manager.dart';
import '../../../firebase/db_managers/season_programme_package_db_manager.dart';
import '../../../models/event/event_head.dart';
import '../../../models/post_tag.dart';
import '../../../models/post_template.dart';
import '../../../models/season_programme.dart';
import '../../../models/user_location.dart';
import '../../../src/localization/app_localizations.dart';
import '../../../utility/dialog_manager.dart';
import '../../../widgets/common/load_progress_body.dart';
import '../../../widgets/responsive_content.dart';
import 'season_programme_fields.dart';
import 'season_programme_line_page.dart';
import '../../../utility/load_error_guidance.dart';

class SeasonProgrammePackagePage extends StatefulWidget {
  const SeasonProgrammePackagePage({
    super.key,
    required this.location,
    required this.package,
    required this.tags,
    required this.templates,
  });

  final UserLocation location;
  final SeasonProgrammePackage? package;
  final List<PostTag> tags;
  final List<PostTemplate> templates;

  @override
  State<SeasonProgrammePackagePage> createState() =>
      _SeasonProgrammePackagePageState();
}

class _SeasonProgrammePackagePageState
    extends State<SeasonProgrammePackagePage> {
  final SeasonProgrammePackageDBManager _db = SeasonProgrammePackageDBManager();

  bool _loading = true;
  bool _dirty = false;
  bool _allowPop = false;
  Object? _error;
  String? _rootId;
  List<EventHead> _parents = const [];
  List<SeasonProgrammeLine> _lines = const [];

  @override
  void initState() {
    super.initState();
    _rootId = widget.package?.locationRootPostId;
    _lines = [
      for (final line in widget.package?.lines ?? const <SeasonProgrammeLine>[])
        line.copy(includeEventTypePost: false),
    ];
    _loadParents();
  }

  Future<void> _loadParents() async {
    try {
      final parents =
          await EventHeadDBManager().fetchPeriodParentHeads(limit: 200);
      parents.sort((a, b) => a.title.compareTo(b.title));
      if (!mounted) return;
      setState(() {
        _parents = parents;
        _loading = false;
      });
    } catch (e, stack) {
      debugPrint('Failed to load period parents: $e\n$stack');
      if (!mounted) return;
      setState(() {
        _error = LoadFailure.capture(e, stack);
        _loading = false;
      });
    }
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
          locationName: widget.location.name,
          tags: widget.tags,
          templates: widget.templates,
          takenTagIds: taken,
          enabledLabel: l10n.seasonProgrammesIncludeNext,
          existing: existing,
        ),
      ),
    );
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context)!;
    final package = SeasonProgrammePackage(
      id: widget.location.id,
      location: widget.location.name,
      locationRootPostId: _rootId,
      lines: _lines,
    );
    final saved = await DialogManager.runWithProgressDialog(
      context: context,
      title: l10n.seasonProgrammesSaving,
      errorDescription: (_) => l10n.seasonProgrammesSaveFailed,
      action: () => _db.save(package),
    );
    if (!saved || !mounted) return;
    _pop(true);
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
    final rootValue =
        _parents.any((head) => head.id == _rootId) ? _rootId : null;

    return PopScope(
      canPop: _allowPop,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        _maybePop();
      },
      child: Scaffold(
        backgroundColor: colorScheme.surface,
        appBar: AppBar(
          title: Text(l10n.seasonProgrammesDefaults),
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
                      onRetry: _loadParents,
                      errorTitle: l10n.seasonProgrammesLoadFailed,
                    )
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(0, 16, 0, 32),
                      children: [
                        if (_parents.isEmpty)
                          SeasonProgrammeEmpty(
                            icon: Icons.account_tree_outlined,
                            title: l10n.seasonProgrammesMissingRootChoiceTitle,
                            body: l10n.seasonProgrammesMissingRootChoiceBody,
                          )
                        else
                          DropdownButtonFormField<String>(
                            key: ValueKey('root-$rootValue'),
                            initialValue: rootValue,
                            decoration: seasonFieldDecoration(
                              l10n.seasonProgrammesRootPost,
                              helper: l10n.seasonProgrammesRootHelp,
                              icon: Icons.account_tree_outlined,
                            ),
                            items: [
                              for (final head in _parents)
                                DropdownMenuItem(
                                  value: head.id,
                                  child: Text(
                                    head.title.trim().isEmpty
                                        ? head.id
                                        : head.title,
                                  ),
                                ),
                            ],
                            onChanged: (value) => setState(() {
                              _rootId = value;
                              _dirty = true;
                            }),
                          ),
                        const SizedBox(height: 24),
                        Text(
                          l10n.seasonProgrammesServices,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 8),
                        if (_lines.isEmpty)
                          Text(l10n.seasonProgrammesNoServices)
                        else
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
                              onRemove: () => setState(() {
                                _lines = [
                                  for (var i = 0; i < _lines.length; i++)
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
                        const SizedBox(height: 8),
                        OutlinedButton.icon(
                          onPressed: _addLine,
                          icon: const Icon(Icons.add),
                          label: Text(l10n.seasonProgrammesAddService),
                        ),
                        const SizedBox(height: 20),
                        FilledButton(
                          onPressed: _save,
                          child: Text(l10n.seasonProgrammesSave),
                        ),
                      ],
                    ),
        ),
      ),
    );
  }
}
