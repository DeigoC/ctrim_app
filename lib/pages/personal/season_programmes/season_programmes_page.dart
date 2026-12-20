import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../firebase/db_managers/season_programme_db_manager.dart';
import '../../../firebase/db_managers/season_programme_package_db_manager.dart';
import '../../../models/season_programme.dart';
import '../../../models/user_location.dart';
import '../../../src/localization/app_localizations.dart';
import '../../../utility/app_context.dart';
import '../../../widgets/common/load_progress_body.dart';
import '../../../widgets/responsive_content.dart';
import 'season_programme_location_page.dart';
import '../../../utility/load_error_guidance.dart';

/// Area-admin list of locations. Not a permalink.
class SeasonProgrammesPage extends StatefulWidget {
  const SeasonProgrammesPage({super.key});

  @override
  State<SeasonProgrammesPage> createState() => _SeasonProgrammesPageState();
}

class _SeasonProgrammesPageState extends State<SeasonProgrammesPage> {
  final SeasonProgrammePackageDBManager _packages =
      SeasonProgrammePackageDBManager();
  final SeasonProgrammeDBManager _seasons = SeasonProgrammeDBManager();

  bool _loading = true;
  bool _started = false;
  Object? _error;
  List<SeasonProgrammePackage> _packageList = const [];
  List<SeasonProgramme> _seasonList = const [];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    final allowed = Provider.of<AppContext>(context, listen: false)
        .currentUser
        .canManageVolunteers;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (!allowed) {
        setState(() => _loading = false);
        return;
      }
      _load();
    });
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait([
        _packages.fetchAll(),
        _seasons.fetchAll(),
      ]);
      if (!mounted) return;
      setState(() {
        _packageList = results[0] as List<SeasonProgrammePackage>;
        _seasonList = results[1] as List<SeasonProgramme>;
        _loading = false;
      });
    } catch (e, stack) {
      debugPrint('Failed to load season programmes: $e\n$stack');
      if (!mounted) return;
      setState(() {
        _error = LoadFailure.capture(e, stack);
        _loading = false;
      });
    }
  }

  Future<void> _open(UserLocation location) async {
    await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => SeasonProgrammeLocationPage(location: location),
      ),
    );
    if (mounted) await _load();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    final allowed = context.select<AppContext, bool>(
      (app) => app.currentUser.canManageVolunteers,
    );
    context.select<AppContext, int>((app) => app.catalogsEpoch);
    final locations =
        Provider.of<AppContext>(context, listen: false).activeLocations
          ..sort((a, b) {
            final order = a.displayOrder.compareTo(b.displayOrder);
            if (order != 0) return order;
            return a.name.compareTo(b.name);
          });

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        title: Text(l10n.seasonProgrammesTitle),
        backgroundColor: colorScheme.surface,
        surfaceTintColor: colorScheme.surfaceTint,
      ),
      body: ResponsiveContent(
        narrowPadding: 16,
        child: _body(l10n, colorScheme, allowed, locations),
      ),
    );
  }

  Widget _body(
    AppLocalizations l10n,
    ColorScheme colorScheme,
    bool allowed,
    List<UserLocation> locations,
  ) {
    if (!allowed) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            l10n.seasonProgrammesNotAllowed,
            textAlign: TextAlign.center,
          ),
        ),
      );
    }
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
    if (locations.isEmpty) {
      return _SeasonEmpty(
        icon: Icons.location_off_outlined,
        title: l10n.seasonProgrammesEmptyTitle,
        body: l10n.seasonProgrammesEmptyBody,
      );
    }

    final packages = {for (final item in _packageList) item.id: item};
    final seasonCounts = <String, int>{};
    for (final season in _seasonList) {
      seasonCounts[season.locationId] =
          (seasonCounts[season.locationId] ?? 0) + 1;
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(0, 16, 0, 32),
      children: [
        Text(
          l10n.seasonProgrammesIntro,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
        ),
        const SizedBox(height: 16),
        for (final location in locations) ...[
          _LocationCard(
            title: location.name,
            services: packages[location.id] == null
                ? l10n.seasonProgrammesNotSetUp
                : l10n.seasonProgrammesServiceCount(
                    packages[location.id]!.lines.length,
                  ),
            seasons: l10n.seasonProgrammesSeasonCount(
              seasonCounts[location.id] ?? 0,
            ),
            onTap: () => _open(location),
          ),
          const SizedBox(height: 12),
        ],
      ],
    );
  }
}

class _LocationCard extends StatelessWidget {
  const _LocationCard({
    required this.title,
    required this.services,
    required this.seasons,
    required this.onTap,
  });

  final String title;
  final String services;
  final String seasons;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Material(
      color: colorScheme.surfaceContainerLow.withValues(alpha: 0.65),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colorScheme.outlineVariant),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 4),
                    Text(
                      '$services · $seasons',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: colorScheme.onSurfaceVariant),
            ],
          ),
        ),
      ),
    );
  }
}

class _SeasonEmpty extends StatelessWidget {
  const _SeasonEmpty({
    required this.icon,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: colorScheme.primaryContainer,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: colorScheme.onPrimaryContainer),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              style: Theme.of(context).textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              body,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
