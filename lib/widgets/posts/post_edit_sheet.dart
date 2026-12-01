import 'package:flutter/material.dart';

import '../../src/localization/app_localizations.dart';
import '../common/action_sheet.dart';

enum _PostEditSheetPage { menu, schedule, team, more, related }

/// Admin/editor actions for a post, styled like BulletinSettingSheet.
///
/// Primary jobs stay on the first page. Schedule, Team, and More open nested
/// pages; Related opens from More. Each page is stateless; only which page is
/// open is remembered here.
class PostEditSheet extends StatefulWidget {
  const PostEditSheet({
    super.key,
    required this.isLeader,
    required this.hasParent,
    required this.onEditAbout,
    required this.onEditTitle,
    required this.onAddSchedule,
    required this.onArrangeSchedule,
    required this.onApplySchedulePreset,
    required this.onApplyExpectedAttendancePreset,
    required this.onEditMedia,
    required this.onManageContributors,
    required this.onManageLeadSpeaker,
    required this.onOpenPeopleTab,
    required this.onCreateSibling,
    required this.onCreateChild,
    required this.onBulkCreate,
    required this.onNotifyBroadcast,
    required this.onNotifyScheduled,
  });

  final bool isLeader;
  final bool hasParent;
  final VoidCallback onEditAbout;
  final VoidCallback onEditTitle;
  final VoidCallback onAddSchedule;
  final VoidCallback onArrangeSchedule;
  final VoidCallback onApplySchedulePreset;
  final VoidCallback onApplyExpectedAttendancePreset;
  final VoidCallback onEditMedia;
  final VoidCallback onManageContributors;
  final VoidCallback onManageLeadSpeaker;
  final VoidCallback onOpenPeopleTab;
  final VoidCallback onCreateSibling;
  final VoidCallback onCreateChild;
  final VoidCallback onBulkCreate;
  final VoidCallback onNotifyBroadcast;
  final VoidCallback onNotifyScheduled;

  @override
  State<PostEditSheet> createState() => _PostEditSheetState();
}

class _PostEditSheetState extends State<PostEditSheet> {
  _PostEditSheetPage _page = _PostEditSheetPage.menu;

  void _open(_PostEditSheetPage page) => setState(() => _page = page);

  void _backToMenu() => setState(() => _page = _PostEditSheetPage.menu);

  void _back() {
    if (_page == _PostEditSheetPage.related) {
      _open(_PostEditSheetPage.more);
      return;
    }
    _backToMenu();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final onMenu = _page == _PostEditSheetPage.menu;

    return PopScope(
      canPop: onMenu,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop || onMenu) return;
        _back();
      },
      child: ActionSheetShell(
        icon: _icon,
        title: _title(l10n),
        subtitle: _subtitle(l10n),
        onBack: onMenu ? null : _back,
        contentKey: ValueKey(_page),
        children: [
          AnimatedSize(
            duration: const Duration(milliseconds: 280),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              switchInCurve: Curves.easeOut,
              switchOutCurve: Curves.easeIn,
              layoutBuilder: (currentChild, previousChildren) =>
                  currentChild ?? const SizedBox.shrink(),
              child: _body(l10n),
            ),
          ),
        ],
      ),
    );
  }

  IconData get _icon {
    switch (_page) {
      case _PostEditSheetPage.menu:
        return Icons.edit_note;
      case _PostEditSheetPage.schedule:
        return Icons.event;
      case _PostEditSheetPage.team:
        return Icons.groups_outlined;
      case _PostEditSheetPage.more:
        return Icons.more_horiz;
      case _PostEditSheetPage.related:
        return Icons.account_tree_outlined;
    }
  }

  String _title(AppLocalizations l10n) {
    switch (_page) {
      case _PostEditSheetPage.menu:
        return l10n.postEditMenuTitle;
      case _PostEditSheetPage.schedule:
        return l10n.postEditScheduleTitle;
      case _PostEditSheetPage.team:
        return l10n.postEditTeamTitle;
      case _PostEditSheetPage.more:
        return l10n.postEditMoreTitle;
      case _PostEditSheetPage.related:
        return l10n.postEditRelatedPageTitle;
    }
  }

  String _subtitle(AppLocalizations l10n) {
    switch (_page) {
      case _PostEditSheetPage.menu:
        return l10n.postEditMenuSubtitle;
      case _PostEditSheetPage.schedule:
        return l10n.postEditScheduleSubtitle;
      case _PostEditSheetPage.team:
        return l10n.postEditTeamSubtitle;
      case _PostEditSheetPage.more:
        return widget.isLeader
            ? l10n.postEditMoreSubtitleLeader
            : l10n.postEditMoreSubtitle;
      case _PostEditSheetPage.related:
        return _relatedSubtitle(l10n);
    }
  }

  String _relatedSubtitle(AppLocalizations l10n) {
    return widget.hasParent
        ? l10n.postEditRelatedWithSiblingSubtitle
        : l10n.postEditRelatedSubtitle;
  }

  Widget _body(AppLocalizations l10n) {
    switch (_page) {
      case _PostEditSheetPage.menu:
        return _PostEditMenu(
          key: const ValueKey(_PostEditSheetPage.menu),
          isLeader: widget.isLeader,
          onEditAbout: widget.onEditAbout,
          onEditTitle: widget.onEditTitle,
          onEditMedia: widget.onEditMedia,
          onOpenPeopleTab: widget.onOpenPeopleTab,
          onOpenSchedule: () => _open(_PostEditSheetPage.schedule),
          onOpenTeam: () => _open(_PostEditSheetPage.team),
          onOpenMore: () => _open(_PostEditSheetPage.more),
        );
      case _PostEditSheetPage.schedule:
        return _PostEditSchedulePage(
          key: const ValueKey(_PostEditSheetPage.schedule),
          onAddSchedule: widget.onAddSchedule,
          onArrangeSchedule: widget.onArrangeSchedule,
          onApplySchedulePreset: widget.onApplySchedulePreset,
        );
      case _PostEditSheetPage.team:
        return _PostEditTeamPage(
          key: const ValueKey(_PostEditSheetPage.team),
          onManageLeadSpeaker: widget.onManageLeadSpeaker,
          onManageContributors: widget.onManageContributors,
        );
      case _PostEditSheetPage.more:
        return _PostEditMorePage(
          key: const ValueKey(_PostEditSheetPage.more),
          isLeader: widget.isLeader,
          relatedTitle: l10n.postEditRelatedTitle,
          relatedSubtitle: _relatedSubtitle(l10n),
          onApplyExpectedAttendancePreset:
              widget.onApplyExpectedAttendancePreset,
          onOpenRelated: () => _open(_PostEditSheetPage.related),
          onNotifyBroadcast: widget.onNotifyBroadcast,
          onNotifyScheduled: widget.onNotifyScheduled,
        );
      case _PostEditSheetPage.related:
        return _PostEditRelatedPage(
          key: const ValueKey(_PostEditSheetPage.related),
          hasParent: widget.hasParent,
          onCreateSibling: widget.onCreateSibling,
          onCreateChild: widget.onCreateChild,
          onBulkCreate: widget.onBulkCreate,
        );
    }
  }
}

class _PostEditMenu extends StatelessWidget {
  const _PostEditMenu({
    super.key,
    required this.isLeader,
    required this.onEditAbout,
    required this.onEditTitle,
    required this.onEditMedia,
    required this.onOpenPeopleTab,
    required this.onOpenSchedule,
    required this.onOpenTeam,
    required this.onOpenMore,
  });

  final bool isLeader;
  final VoidCallback onEditAbout;
  final VoidCallback onEditTitle;
  final VoidCallback onEditMedia;
  final VoidCallback onOpenPeopleTab;
  final VoidCallback onOpenSchedule;
  final VoidCallback onOpenTeam;
  final VoidCallback onOpenMore;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ActionSheetSectionLabel(l10n.postEditContentSection),
        ActionSheetOptionGrid(
          children: [
            ActionSheetOption(
              icon: Icons.article_outlined,
              color: Colors.blue,
              title: l10n.postEditAboutTitle,
              subtitle: l10n.postEditAboutSubtitle,
              onTap: onEditAbout,
            ),
            ActionSheetOption(
              icon: Icons.title,
              color: Colors.indigo,
              title: l10n.postEditTitleDetailsTitle,
              subtitle: l10n.postEditTitleDetailsSubtitle,
              onTap: onEditTitle,
            ),
            ActionSheetOption(
              icon: Icons.photo_library_outlined,
              color: Colors.purple,
              title: l10n.postEditMediaTitle,
              subtitle: l10n.postEditMediaSubtitle,
              onTap: onEditMedia,
            ),
          ],
        ),
        ActionSheetSectionLabel(l10n.postEditPeopleSection),
        ActionSheetOptionGrid(
          children: [
            ActionSheetOption(
              icon: Icons.groups_outlined,
              color: Colors.pink,
              title: l10n.postEditPeopleTitle,
              subtitle: l10n.postEditPeopleSubtitle,
              onTap: onOpenPeopleTab,
            ),
          ],
        ),
        const SizedBox(height: 8),
        ActionSheetOptionGrid(
          children: [
            ActionSheetOption(
              icon: Icons.event,
              color: Colors.teal,
              title: l10n.postEditScheduleTitle,
              subtitle: l10n.postEditScheduleSubtitle,
              onTap: onOpenSchedule,
            ),
            ActionSheetOption(
              icon: Icons.record_voice_over_outlined,
              color: Colors.deepPurple,
              title: l10n.postEditTeamTitle,
              subtitle: l10n.postEditTeamSubtitle,
              onTap: onOpenTeam,
            ),
            ActionSheetOption(
              icon: Icons.more_horiz,
              color: Colors.blueGrey,
              title: l10n.postEditMoreTitle,
              subtitle: isLeader
                  ? l10n.postEditMoreSubtitleLeader
                  : l10n.postEditMoreSubtitle,
              onTap: onOpenMore,
            ),
          ],
        ),
      ],
    );
  }
}

class _PostEditSchedulePage extends StatelessWidget {
  const _PostEditSchedulePage({
    super.key,
    required this.onAddSchedule,
    required this.onArrangeSchedule,
    required this.onApplySchedulePreset,
  });

  final VoidCallback onAddSchedule;
  final VoidCallback onArrangeSchedule;
  final VoidCallback onApplySchedulePreset;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return ActionSheetOptionGrid(
      children: [
        ActionSheetOption(
          icon: Icons.event,
          color: Colors.teal,
          title: l10n.postEditAddScheduleTitle,
          subtitle: l10n.postEditAddScheduleSubtitle,
          onTap: onAddSchedule,
        ),
        ActionSheetOption(
          icon: Icons.swap_vert,
          color: Colors.orange,
          title: l10n.scheduleArrangeTitle,
          subtitle: l10n.scheduleArrangeSubtitle,
          onTap: onArrangeSchedule,
        ),
        ActionSheetOption(
          icon: Icons.view_timeline_outlined,
          color: Colors.teal,
          title: l10n.postEditApplySchedulePresetTitle,
          subtitle: l10n.postEditApplySchedulePresetSubtitle,
          onTap: onApplySchedulePreset,
        ),
      ],
    );
  }
}

class _PostEditTeamPage extends StatelessWidget {
  const _PostEditTeamPage({
    super.key,
    required this.onManageLeadSpeaker,
    required this.onManageContributors,
  });

  final VoidCallback onManageLeadSpeaker;
  final VoidCallback onManageContributors;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return ActionSheetOptionGrid(
      children: [
        ActionSheetOption(
          icon: Icons.record_voice_over_outlined,
          color: Colors.deepPurple,
          title: l10n.postEditSpeakersTitle,
          subtitle: l10n.postEditSpeakersSubtitle,
          onTap: onManageLeadSpeaker,
        ),
        ActionSheetOption(
          icon: Icons.group_outlined,
          color: Colors.orange,
          title: l10n.postEditContributorsTitle,
          subtitle: l10n.postEditContributorsSubtitle,
          onTap: onManageContributors,
        ),
      ],
    );
  }
}

class _PostEditMorePage extends StatelessWidget {
  const _PostEditMorePage({
    super.key,
    required this.isLeader,
    required this.relatedTitle,
    required this.relatedSubtitle,
    required this.onApplyExpectedAttendancePreset,
    required this.onOpenRelated,
    required this.onNotifyBroadcast,
    required this.onNotifyScheduled,
  });

  final bool isLeader;
  final String relatedTitle;
  final String relatedSubtitle;
  final VoidCallback onApplyExpectedAttendancePreset;
  final VoidCallback onOpenRelated;
  final VoidCallback onNotifyBroadcast;
  final VoidCallback onNotifyScheduled;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ActionSheetOptionGrid(
          children: [
            ActionSheetOption(
              icon: Icons.person_add_alt_1_outlined,
              color: Colors.pink,
              title: l10n.postEditApplyExpectedAttendanceTitle,
              subtitle: l10n.postEditApplyExpectedAttendanceSubtitle,
              onTap: onApplyExpectedAttendancePreset,
            ),
            if (isLeader)
              ActionSheetOption(
                icon: Icons.account_tree_outlined,
                color: Colors.deepOrange,
                title: relatedTitle,
                subtitle: relatedSubtitle,
                onTap: onOpenRelated,
              ),
          ],
        ),
        if (isLeader) ...[
          ActionSheetSectionLabel(l10n.postEditNotifySection),
          ActionSheetOptionGrid(
            children: [
              ActionSheetOption(
                icon: Icons.campaign_outlined,
                color: Colors.red,
                title: l10n.postEditBroadcastTitle,
                subtitle: l10n.postEditBroadcastSubtitle,
                onTap: onNotifyBroadcast,
              ),
              ActionSheetOption(
                icon: Icons.notifications_active_outlined,
                color: Colors.amber.shade800,
                title: l10n.postEditScheduledMembersTitle,
                subtitle: l10n.postEditScheduledMembersSubtitle,
                onTap: onNotifyScheduled,
              ),
            ],
          ),
        ],
      ],
    );
  }
}

class _PostEditRelatedPage extends StatelessWidget {
  const _PostEditRelatedPage({
    super.key,
    required this.hasParent,
    required this.onCreateSibling,
    required this.onCreateChild,
    required this.onBulkCreate,
  });

  final bool hasParent;
  final VoidCallback onCreateSibling;
  final VoidCallback onCreateChild;
  final VoidCallback onBulkCreate;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return ActionSheetOptionGrid(
      children: [
        if (hasParent)
          ActionSheetOption(
            icon: Icons.account_tree_outlined,
            color: Colors.brown,
            title: l10n.postEditCreateSiblingTitle,
            subtitle: l10n.postEditCreateSiblingSubtitle,
            onTap: onCreateSibling,
          ),
        ActionSheetOption(
          icon: Icons.subdirectory_arrow_right,
          color: Colors.deepOrange,
          title: l10n.postEditCreateChildTitle,
          subtitle: l10n.postEditCreateChildSubtitle,
          onTap: onCreateChild,
        ),
        ActionSheetOption(
          icon: Icons.calendar_month,
          color: Colors.cyan,
          title: l10n.postEditBulkCreateTitle,
          subtitle: l10n.postEditBulkCreateSubtitle,
          onTap: onBulkCreate,
        ),
      ],
    );
  }
}
