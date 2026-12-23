import 'package:flutter/material.dart';

import '../../models/cell_group.dart';
import '../../src/localization/app_localizations.dart';
import '../../widgets/app_search_bar.dart';
import '../../widgets/common/permalink_app_bar_leading.dart';
import '../../widgets/responsive_content.dart';
import '../../widgets/surveys/survey_empty_state.dart';

/// Picks the cell group a Personal-started survey belongs to.
class SelectSurveyCellGroupPage extends StatefulWidget {
  const SelectSurveyCellGroupPage({
    super.key,
    required this.groups,
  });

  final List<CellGroup> groups;

  @override
  State<SelectSurveyCellGroupPage> createState() =>
      _SelectSurveyCellGroupPageState();
}

class _SelectSurveyCellGroupPageState extends State<SelectSurveyCellGroupPage> {
  final TextEditingController _search = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<CellGroup> get _visible {
    final query = _query.trim().toLowerCase();
    final groups = [
      for (final group in widget.groups)
        if (query.isEmpty || group.name.toLowerCase().contains(query)) group,
    ];
    groups.sort(
      (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
    );
    return groups;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final groups = _visible;

    return Scaffold(
      backgroundColor: colorScheme.surface,
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            pinned: true,
            backgroundColor: colorScheme.surface,
            surfaceTintColor: colorScheme.surfaceTint,
            leading: PermalinkAppBarLeading.homeOrNull(context),
            title: Text(l10n.surveysChooseGroup),
          ),
          SliverToBoxAdapter(
            child: ResponsiveContent(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AppSearchBar(
                      controller: _search,
                      hintText: l10n.surveysChooseGroupSearch,
                      onChanged: (value) => setState(() => _query = value),
                    ),
                    const SizedBox(height: 16),
                    if (groups.isEmpty)
                      SurveyEmptyState(
                        icon: Icons.groups_outlined,
                        title: l10n.surveysNoGroupsMatch,
                        body: l10n.surveysChooseGroupHint,
                      )
                    else
                      for (var i = 0; i < groups.length; i++) ...[
                        if (i > 0) const SizedBox(height: 12),
                        Material(
                          color: colorScheme.surfaceContainerLow
                              .withValues(alpha: 0.65),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                            side: BorderSide(color: colorScheme.outlineVariant),
                          ),
                          child: InkWell(
                            onTap: () => Navigator.of(context).pop(groups[i]),
                            borderRadius: BorderRadius.circular(16),
                            child: Padding(
                              padding:
                                  const EdgeInsets.fromLTRB(16, 14, 12, 14),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          groups[i].name,
                                          style: theme.textTheme.titleMedium
                                              ?.copyWith(
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          groups[i].location,
                                          style: theme.textTheme.bodyMedium
                                              ?.copyWith(
                                            color: colorScheme.onSurfaceVariant,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Icon(
                                    Icons.chevron_right,
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
