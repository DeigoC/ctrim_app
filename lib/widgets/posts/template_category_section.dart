import 'package:flutter/material.dart';

import '../../models/post_template.dart';
import '../../src/localization/app_localizations.dart';
import '../../utility/weekday_copy.dart';

/// Collapsible Cell Groups / Services block on template lists.
///
/// Both kinds start closed. The header shows how many templates are inside;
/// expanding reveals [child].
class TemplateCategorySection extends StatelessWidget {
  const TemplateCategorySection({
    super.key,
    required this.category,
    required this.templateCount,
    required this.expanded,
    required this.onToggle,
    required this.child,
  });

  final PostTemplateCategory category;
  final int templateCount;
  final bool expanded;
  final VoidCallback onToggle;
  final Widget child;

  static String countLabel(final AppLocalizations l10n, final int count) {
    return l10n.templateCategoryCount(count);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final l10n = AppLocalizations.of(context)!;
    final isServices = category == PostTemplateCategory.service;

    return Card(
      elevation: 0,
      color: colorScheme.surfaceContainerLow,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            button: true,
            expanded: expanded,
            child: InkWell(
              onTap: onToggle,
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: colorScheme.primary.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        isServices
                            ? Icons.event_outlined
                            : Icons.groups_outlined,
                        color: colorScheme.primary,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            localizedTemplateCategoryLabel(l10n, category),
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            isServices
                                ? l10n.templateCategoryServicesHelper
                                : l10n.templateCategoryCellGroupsHelper,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            countLabel(l10n, templateCount),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 200),
                      child: Icon(
                        expanded ? Icons.expand_less : Icons.expand_more,
                        key: ValueKey(expanded),
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 280),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: expanded
                ? Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                    child: child,
                  )
                : const SizedBox(width: double.infinity),
          ),
        ],
      ),
    );
  }
}
