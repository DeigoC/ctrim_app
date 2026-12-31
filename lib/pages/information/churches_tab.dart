import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/info/church_info.dart';
import '../../src/localization/app_localizations.dart';
import '../../utility/app_context.dart';
import '../../utility/app_links.dart';
import '../../utility/church_hierarchy.dart';
import '../../utility/responsive_layout.dart';
import '../../utility/shell_nav_scroll.dart';
import '../../widgets/common/load_progress_body.dart';
import 'edit_info_body_page.dart';
import 'info_tab_widgets.dart';

class _ChurchListEntry {
  const _ChurchListEntry({required this.church, this.parentTitle});

  final ChurchInfo church;
  final String? parentTitle;
}

class ChurchesTab extends StatelessWidget {
  const ChurchesTab({
    super.key,
    required this.churchesFuture,
    required this.onRefresh,
  });

  final Future<List<ChurchInfo>> churchesFuture;
  final VoidCallback onRefresh;

  Future<List<_ChurchListEntry>> _entriesFuture({
    required bool includeHidden,
  }) async {
    final all = await churchesFuture;
    return ChurchHierarchy.forChurchesTab(all, includeHidden: includeHidden)
        .map(
          (church) => _ChurchListEntry(
            church: church,
            parentTitle: ChurchHierarchy.parentOf(
              all,
              church,
              includeHidden: includeHidden,
            )?.title,
          ),
        )
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final canManageInfo =
        context.select((AppContext c) => c.currentUser.canManageInfo);

    return FutureBuilder<List<_ChurchListEntry>>(
      future: _entriesFuture(includeHidden: canManageInfo),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          if (snapshot.hasError) {
            return InfoErrorState(
              error: snapshot.error,
              stackTrace: snapshot.stackTrace,
              canManageInfo: canManageInfo,
              addLabel: 'Add Church',
              addDescription: 'Create a new church information record.',
              onRetry: onRefresh,
              onAdd: () => _openAddChurch(context),
            );
          }
          return const LoadProgressBody(
            message: 'Loading…',
            completedSteps: 0,
            totalSteps: 1,
          );
        }

        final entries = snapshot.data!;
        final main = entries.where((e) => e.church.isFullChurch).toList();
        final outreaches = entries.where((e) => e.church.isOutreach).toList();

        if (main.isEmpty && outreaches.isEmpty && !canManageInfo) {
          return const InfoEmptyState(
            message: 'No church information available yet.',
          );
        }

        final l10n = AppLocalizations.of(context)!;
        final mobileItemHeight = MediaQuery.sizeOf(context).height * 0.36;

        return LayoutBuilder(
          builder: (context, constraints) {
            final contentWidth = constraints.maxWidth;
            final isWideScreen = ResponsiveLayout.isWideScreenOf(context);
            final maxWidth = ResponsiveLayout.maxContentWidth(contentWidth);
            final horizontalPadding = isWideScreen
                ? ((contentWidth - maxWidth) / 2).clamp(16.0, double.infinity)
                : 16.0;
            final crossAxisCount =
                ResponsiveLayout.cardCrossAxisCount(context, contentWidth);
            final bottomInset = ShellNavScroll.listBottomInset(
              wide: isWideScreen,
              bottomPadding: MediaQuery.paddingOf(context).bottom,
            );

            return CustomScrollView(
              key: const PageStorageKey<String>('information_churches_tab'),
              slivers: [
                if (main.isNotEmpty || canManageInfo) ...[
                  SliverToBoxAdapter(
                    child: _SectionHeader(
                      title: l10n.churchesTabMainSectionTitle,
                      horizontalPadding: horizontalPadding,
                      topPadding: 16,
                    ),
                  ),
                  _churchCardsSliver(
                    context: context,
                    entries: main,
                    isWideScreen: isWideScreen,
                    horizontalPadding: horizontalPadding,
                    crossAxisCount: crossAxisCount,
                    mobileItemHeight: mobileItemHeight,
                    trailingAdd: canManageInfo,
                  ),
                ],
                if (outreaches.isNotEmpty) ...[
                  SliverToBoxAdapter(
                    child: _SectionHeader(
                      title: l10n.churchesTabOutreachSectionTitle,
                      horizontalPadding: horizontalPadding,
                      topPadding: 28,
                    ),
                  ),
                  _churchCardsSliver(
                    context: context,
                    entries: outreaches,
                    isWideScreen: isWideScreen,
                    horizontalPadding: horizontalPadding,
                    crossAxisCount: crossAxisCount,
                    mobileItemHeight: mobileItemHeight,
                    trailingAdd: false,
                  ),
                ],
                SliverToBoxAdapter(child: SizedBox(height: 24 + bottomInset)),
              ],
            );
          },
        );
      },
    );
  }

  Widget _churchCardsSliver({
    required BuildContext context,
    required List<_ChurchListEntry> entries,
    required bool isWideScreen,
    required double horizontalPadding,
    required int crossAxisCount,
    required double mobileItemHeight,
    required bool trailingAdd,
  }) {
    final itemCount = entries.length + (trailingAdd ? 1 : 0);
    if (itemCount == 0) {
      return const SliverToBoxAdapter(child: SizedBox.shrink());
    }

    if (isWideScreen) {
      return SliverPadding(
        padding:
            EdgeInsets.fromLTRB(horizontalPadding, 8, horizontalPadding, 0),
        sliver: SliverGrid(
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: crossAxisCount,
            childAspectRatio: 16 / 9,
            crossAxisSpacing: 16,
            mainAxisSpacing: 16,
          ),
          delegate: SliverChildBuilderDelegate(
            (context, index) {
              if (trailingAdd && index == entries.length) {
                return InfoAddContentCard(
                  label: 'Add Church',
                  description: 'Create a new church information record.',
                  onTap: () => _openAddChurch(context),
                );
              }
              return _churchCard(context, entries[index], wide: true);
            },
            childCount: itemCount,
          ),
        ),
      );
    }

    return SliverPadding(
      padding: EdgeInsets.fromLTRB(horizontalPadding, 4, horizontalPadding, 0),
      sliver: SliverList(
        delegate: SliverChildBuilderDelegate(
          (context, index) {
            final isAdd = trailingAdd && index == entries.length;
            final child = isAdd
                ? InfoAddContentCard(
                    label: 'Add Church',
                    description: 'Create a new church information record.',
                    onTap: () => _openAddChurch(context),
                  )
                : _churchCard(context, entries[index], wide: false);
            return Padding(
              padding: EdgeInsets.only(bottom: index == itemCount - 1 ? 0 : 12),
              child: isAdd
                  ? child
                  : SizedBox(height: mobileItemHeight, child: child),
            );
          },
          childCount: itemCount,
        ),
      ),
    );
  }

  Widget _churchCard(
    BuildContext context,
    _ChurchListEntry entry, {
    required bool wide,
  }) {
    final l10n = AppLocalizations.of(context)!;
    final church = entry.church;
    final subtitle = _churchListSubtitle(
      church: church,
      parentTitle: entry.parentTitle,
      l10n: l10n,
    );

    return InfoHeroOverlayCard(
      imageUrl: church.imgSrc,
      heroTag: 'info_church_${church.id}',
      onTap: () => openInfoDetailAndRefresh(
        context: context,
        open: () => AppLinks.openChurch(
          context,
          id: church.id,
          church: church,
        ),
        onRefresh: onRefresh,
      ),
      overlay: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            church.title,
            style: TextStyle(
              fontSize: wide ? 26 : 32,
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
          if (church.isHidden) ...[
            const SizedBox(height: 4),
            Text(
              l10n.churchesTabHiddenBadge,
              style: TextStyle(
                fontSize: wide ? 13 : 14,
                color: Colors.white.withValues(alpha: 0.9),
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          if (subtitle != null) ...[
            const SizedBox(height: 4),
            Text(
              subtitle,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: wide ? 14 : 16,
                color: Colors.white.withValues(alpha: 0.85),
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _openAddChurch(BuildContext context) {
    return openInfoEditorAndRefresh(
      context: context,
      editor: EditInfoBodyPage.forChurch(),
      onRefresh: onRefresh,
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.title,
    required this.horizontalPadding,
    required this.topPadding,
  });

  final String title;
  final double horizontalPadding;
  final double topPadding;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(
          horizontalPadding, topPadding, horizontalPadding, 4),
      child: Text(
        title,
        style: theme.textTheme.titleMedium?.copyWith(
          fontWeight: FontWeight.w600,
          color: theme.colorScheme.onSurface,
        ),
      ),
    );
  }
}

/// Line under the title on a Churches card.
///
/// A filled subtitle wins. Full churches with no subtitle show the title only.
/// Outreaches with no subtitle name their parent church.
String? _churchListSubtitle({
  required ChurchInfo church,
  required String? parentTitle,
  required AppLocalizations l10n,
}) {
  final summary = church.summary.trim();
  if (summary.isNotEmpty) return summary;
  if (!church.isOutreach) return null;
  final parent = parentTitle?.trim() ?? '';
  if (parent.isNotEmpty) return l10n.churchesTabOutreachOf(parent);
  return null;
}
