import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../src/localization/app_localizations.dart';
import '../../utility/app_context.dart';
import '../../utility/responsive_layout.dart';
import '../../widgets/common/app_empty_state.dart';
import '../../widgets/common/section_tab_bar.dart';
import '../personal/devotionals_page.dart';
import '../personal/guest_registration_page.dart';
import 'devotionals_overview_tab.dart';

/// Devotionals section shell: Overview + Journal (same pattern as Cell Groups).
class DevotionalsHome extends StatefulWidget {
  const DevotionalsHome({
    super.key,
    required this.tabController,
    this.scrollController,
    this.journalDate,
  });

  static const String _ctrimLogo = 'assets/images/ctrim_logo.png';

  final TabController tabController;
  final ScrollController? scrollController;
  final String? journalDate;

  @override
  State<DevotionalsHome> createState() => _DevotionalsHomeState();
}

class _DevotionalsHomeState extends State<DevotionalsHome> {
  @override
  void initState() {
    super.initState();
    widget.tabController.addListener(_onTabChanged);
  }

  @override
  void dispose() {
    widget.tabController.removeListener(_onTabChanged);
    super.dispose();
  }

  void _onTabChanged() {
    if (mounted) setState(() {});
  }

  List<({String label, IconData icon})> _sections(AppLocalizations l10n) => [
        (label: l10n.devotionalsTabOverview, icon: Icons.info_outline),
        (label: l10n.devotionalsTabJournal, icon: Icons.menu_book_outlined),
      ];

  void _openJournal() {
    widget.tabController.animateTo(1);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    context.select((AppContext c) => c.sessionEpoch);
    final showTabBar =
        !ResponsiveLayout.isWideScreen(MediaQuery.sizeOf(context).width);

    return Scaffold(
      body: _buildScrollView(l10n, showTabBar: showTabBar),
    );
  }

  Widget _buildScrollView(AppLocalizations l10n, {required bool showTabBar}) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final sections = _sections(l10n);

    return NestedScrollView(
      controller: widget.scrollController,
      headerSliverBuilder: (_, __) => [
        SliverAppBar.large(
          title: Text(
            showTabBar
                ? l10n.devotionalsTitle
                : sections[widget.tabController.index].label,
            style: theme.textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          centerTitle: false,
          floating: true,
          snap: true,
          backgroundColor: colorScheme.surface,
          surfaceTintColor: colorScheme.surfaceTint,
          leading: showTabBar
              ? Container(
                  margin: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: colorScheme.shadow.withValues(alpha: 0.1),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.asset(
                      DevotionalsHome._ctrimLogo,
                      fit: BoxFit.contain,
                      height: kToolbarHeight,
                      errorBuilder: (context, error, stackTrace) => Container(
                        decoration: BoxDecoration(
                          color: colorScheme.primaryContainer,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          Icons.church,
                          color: colorScheme.primary,
                          size: 24,
                        ),
                      ),
                    ),
                  ),
                )
              : null,
          bottom: showTabBar
              ? SectionTabBar(
                  controller: widget.tabController,
                  tabs: sections
                      .map((section) => Tab(text: section.label))
                      .toList(),
                )
              : null,
        ),
      ],
      body: TabBarView(
        controller: widget.tabController,
        children: [
          DevotionalsOverviewTab(onOpenJournal: _openJournal),
          _JournalTab(date: widget.journalDate),
        ],
      ),
    );
  }
}

class _JournalTab extends StatelessWidget {
  const _JournalTab({this.date});

  final String? date;

  @override
  Widget build(BuildContext context) {
    context.select((AppContext c) => c.sessionEpoch);
    final guest =
        Provider.of<AppContext>(context, listen: false).isCurrentUserGuest;
    if (guest) {
      final l10n = AppLocalizations.of(context)!;
      return AppEmptyState(
        icon: Icons.lock_outline_rounded,
        title: l10n.devotionalsJournalSignInTitle,
        body: l10n.devotionalsJournalSignInBody,
        action: FilledButton(
          onPressed: () {
            Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const GuestRegistrationPage(),
              ),
            );
          },
          child: Text(l10n.signedInPermalinkSignIn),
        ),
      );
    }
    return DevotionalsPage(
      date: date,
      embedded: true,
    );
  }
}
