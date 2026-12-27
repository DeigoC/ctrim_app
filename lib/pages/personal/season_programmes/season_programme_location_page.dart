import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../firebase/db_managers/post_template_db_manager.dart';
import '../../../firebase/db_managers/season_programme_db_manager.dart';
import '../../../firebase/db_managers/season_programme_package_db_manager.dart';
import '../../../models/post_tag.dart';
import '../../../models/post_template.dart';
import '../../../models/season_programme.dart';
import '../../../models/user_location.dart';
import '../../../src/localization/app_localizations.dart';
import '../../../utility/app_context.dart';
import '../../../utility/season_programme_posts.dart';
import '../../../widgets/common/load_progress_body.dart';
import '../../../widgets/information/info_section_card.dart';
import '../../../widgets/responsive_content.dart';
import 'season_programme_detail_page.dart';
import 'season_programme_fields.dart';
import 'season_programme_package_page.dart';
import 'season_programme_wizard_page.dart';
import '../../../utility/load_error_guidance.dart';

class SeasonProgrammeLocationPage extends StatefulWidget {
  const SeasonProgrammeLocationPage({super.key, required this.location});

  final UserLocation location;

  @override
  State<SeasonProgrammeLocationPage> createState() =>
      _SeasonProgrammeLocationPageState();
}

class _SeasonProgrammeLocationPageState
    extends State<SeasonProgrammeLocationPage> {
  final SeasonProgrammePackageDBManager _packages =
      SeasonProgrammePackageDBManager();
  final SeasonProgrammeDBManager _seasons = SeasonProgrammeDBManager();

  bool _loading = true;
  Object? _error;
  SeasonProgrammePackage? _package;
  List<SeasonProgramme> _seasonList = const [];
  List<PostTemplate> _templates = const [];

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
      final results = await Future.wait([
        _packages.fetch(widget.location.id),
        _seasons.fetchForLocation(widget.location.id),
        PostTemplateDBManager().fetchAllTemplates(),
      ]);
      final seasons = await SeasonProgrammePosts.refreshTitleDenorms(
        results[1] as List<SeasonProgramme>,
        db: _seasons,
      );
      if (!mounted) return;
      setState(() {
        _package = results[0] as SeasonProgrammePackage?;
        _seasonList = seasons;
        _templates = results[2] as List<PostTemplate>;
        _loading = false;
      });
    } catch (e, stack) {
      debugPrint('Failed to load location seasons: $e\n$stack');
      if (!mounted) return;
      setState(() {
        _error = LoadFailure.capture(e, stack);
        _loading = false;
      });
    }
  }

  Future<void> _editPackage() async {
    final tags = Provider.of<AppContext>(context, listen: false).allPostTags;
    await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => SeasonProgrammePackagePage(
          location: widget.location,
          package: _package,
          tags: tags,
          templates: _templates,
        ),
      ),
    );
    if (mounted) await _load();
  }

  Future<void> _newSeason() async {
    final package = _package;
    if (package == null || package.locationRootPostId == null) return;
    final tags = Provider.of<AppContext>(context, listen: false).allPostTags;
    final authorId =
        Provider.of<AppContext>(context, listen: false).currentUser.id;
    await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => SeasonProgrammeWizardPage(
          package: package,
          tags: tags,
          templates: _templates,
          authorUserId: authorId,
        ),
      ),
    );
    if (mounted) await _load();
  }

  Future<void> _openSeason(SeasonProgramme season) async {
    final tags = Provider.of<AppContext>(context, listen: false).allPostTags;
    final authorId =
        Provider.of<AppContext>(context, listen: false).currentUser.id;
    await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => SeasonProgrammeDetailPage(
          seasonId: season.id,
          tags: tags,
          templates: _templates,
          authorUserId: authorId,
        ),
      ),
    );
    if (mounted) await _load();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    context.select<AppContext, int>((app) => app.catalogsEpoch);
    final tags = Provider.of<AppContext>(context, listen: false).allPostTags;
    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        title: Text(widget.location.name),
        backgroundColor: colorScheme.surface,
        surfaceTintColor: colorScheme.surfaceTint,
      ),
      body: ResponsiveContent(
        narrowPadding: 16,
        child: _body(l10n, tags),
      ),
    );
  }

  Widget _body(AppLocalizations l10n, List<PostTag> tags) {
    if (_loading) {
      return LoadProgressBody(
        message: l10n.seasonProgrammesLoading,
        completedSteps: 0,
        totalSteps: 1,
      );
    }
    if (_error != null) {
      return LoadProgressBody(
        message: l10n.seasonProgrammesLoading,
        completedSteps: 0,
        totalSteps: 1,
        error: _error,
        onRetry: _load,
        errorTitle: l10n.seasonProgrammesLoadFailed,
      );
    }

    final package = _package;
    final hasRoot = package?.locationRootPostId != null;
    final dateFormat = DateFormat.yMMMd();

    return ListView(
      padding: const EdgeInsets.fromLTRB(0, 16, 0, 32),
      children: [
        InfoSectionCard(
          icon: Icons.playlist_add_check_rounded,
          title: l10n.seasonProgrammesDefaults,
          subtitle: package == null
              ? l10n.seasonProgrammesNotSetUp
              : l10n.seasonProgrammesServiceCount(package.lines.length),
          content: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (package != null)
                for (final line in package.lines) ...[
                  Text(
                    seasonTagName(tags, line.postTagId),
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  Text(
                    seasonLineSummary(
                      l10n: l10n,
                      line: line,
                      tags: tags,
                      templates: _templates,
                      weeksLabel:
                          l10n.seasonProgrammesWeeksValue(line.horizonWeeks),
                    ),
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                  ),
                  const SizedBox(height: 8),
                ],
              if (!hasRoot)
                SeasonProgrammeEmpty(
                  icon: Icons.account_tree_outlined,
                  title: l10n.seasonProgrammesMissingRootTitle,
                  body: l10n.seasonProgrammesMissingRootBody,
                  actionLabel: l10n.seasonProgrammesEditDefaults,
                  onAction: _editPackage,
                )
              else
                FilledButton.tonal(
                  onPressed: _editPackage,
                  child: Text(l10n.seasonProgrammesEditDefaults),
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        InfoSectionCard(
          icon: Icons.calendar_month_outlined,
          title: l10n.seasonProgrammesSeasons,
          content: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (!hasRoot)
                SeasonProgrammeEmpty(
                  icon: Icons.event_busy_outlined,
                  title: l10n.seasonProgrammesMissingRootTitle,
                  body: l10n.seasonProgrammesNeedRoot,
                )
              else if (_seasonList.isEmpty)
                Text(l10n.seasonProgrammesNoSeasons)
              else
                for (final season in _seasonList) ...[
                  _SeasonRow(
                    title: season.title.isEmpty
                        ? l10n.seasonProgrammesTitle
                        : season.title,
                    subtitle: season.hasBounds
                        ? '${dateFormat.format(season.startDate!)} – ${dateFormat.format(season.endDate!)}'
                        : '',
                    openLabel: l10n.seasonProgrammesOpen,
                    onOpen: () => _openSeason(season),
                  ),
                  const SizedBox(height: 8),
                ],
              if (hasRoot) ...[
                const SizedBox(height: 8),
                FilledButton(
                  onPressed: _newSeason,
                  child: Text(l10n.seasonProgrammesNewSeason),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _SeasonRow extends StatelessWidget {
  const _SeasonRow({
    required this.title,
    required this.subtitle,
    required this.openLabel,
    required this.onOpen,
  });

  final String title;
  final String subtitle;
  final String openLabel;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: Theme.of(context).textTheme.titleSmall),
              if (subtitle.isNotEmpty)
                Text(
                  subtitle,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                ),
            ],
          ),
        ),
        TextButton(onPressed: onOpen, child: Text(openLabel)),
      ],
    );
  }
}
