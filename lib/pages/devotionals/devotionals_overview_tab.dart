import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../firebase/db_managers/devotional_db_manager.dart';
import '../../firebase/functions_manager.dart';
import '../../models/devotional_journal.dart';
import '../../models/devotional_plan.dart';
import '../../src/localization/app_localizations.dart';
import '../../utility/app_context.dart';
import '../../utility/app_links.dart';
import '../../utility/cell_group_roster_cache.dart';
import '../../utility/devotional_access.dart';
import '../../utility/devotional_london_date.dart';
import '../../utility/devotional_reminder.dart';
import '../../utility/devotional_session_cache.dart';
import '../../utility/dialog_manager.dart';
import '../../utility/landing_photo_urls.dart';
import '../../utility/load_error_guidance.dart';
import '../../utility/notifications/notification_permission_prompt.dart';
import '../../utility/responsive_layout.dart';
import '../../utility/shell_nav_scroll.dart';
import '../../widgets/common/app_empty_state.dart';
import '../../widgets/common/load_progress_body.dart';
import '../../widgets/information/info_section_card.dart';
import '../../widgets/media/landing_photo_band.dart';
import '../../widgets/responsive_content.dart';
import '../personal/devotional_manage_page.dart';
import '../personal/devotional_review_page.dart';
import '../personal/devotionals_page.dart';
import '../personal/guest_registration_page.dart';

/// Devotionals Overview: photo, today's chapter, own status, reminder,
/// leader review, and Manage devotionals. Guests see teaching and sign-in.
class DevotionalsOverviewTab extends StatefulWidget {
  const DevotionalsOverviewTab({
    super.key,
    required this.onOpenJournal,
  });

  final VoidCallback onOpenJournal;

  @override
  State<DevotionalsOverviewTab> createState() => _DevotionalsOverviewTabState();
}

class _DevotionalsOverviewTabState extends State<DevotionalsOverviewTab> {
  final DevotionalDBManager _db = DevotionalDBManager();
  final CloudFunctionManager _functions = CloudFunctionManager();

  bool _loading = true;
  bool _saving = false;
  Object? _error;
  bool _optedIn = false;
  bool _canStart = false;
  bool _reminderEnabled = false;
  String _reminderTime = DevotionalReminder.defaultTime;
  DevotionalPlan? _plan;
  DevotionalDay? _day;
  DevotionalProgress? _todayProgress;
  String? _sessionUserId;
  int? _sessionEpoch;
  int _loadGeneration = 0;

  String get _today => DevotionalLondonDate.todayIso();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final appContext = Provider.of<AppContext>(context);
    final userId = appContext.currentUser.id;
    final epoch = appContext.sessionEpoch;
    if (_sessionUserId == userId && _sessionEpoch == epoch) return;
    _sessionUserId = userId;
    _sessionEpoch = epoch;
    if (appContext.isCurrentUserGuest) {
      _resetGuest();
      return;
    }
    _loading = true;
    _error = null;
    _load();
  }

  void _resetGuest() {
    _loadGeneration++;
    _loading = false;
    _error = null;
    _optedIn = false;
    _canStart = false;
    _reminderEnabled = false;
    _reminderTime = DevotionalReminder.defaultTime;
    _plan = null;
    _day = null;
    _todayProgress = null;
  }

  Future<void> _load() async {
    final generation = ++_loadGeneration;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final appContext = Provider.of<AppContext>(context, listen: false);
      if (appContext.isCurrentUserGuest) {
        if (!mounted || generation != _loadGeneration) return;
        setState(() => _loading = false);
        return;
      }
      DevotionalSessionCache.bindViewer(
        authId: appContext.currentUser.authID,
        userId: appContext.currentUser.id,
      );
      final user = appContext.currentUser;
      final listedLeader = DevotionalAccess.isListedLeader(
        user: user,
        groups: appContext.allCellGroups,
      );
      final mayNeedRoster = !user.isLeader && !listedLeader;
      final rosterFuture = mayNeedRoster
          ? CellGroupRosterCache.ensureLoaded(
              appContext.allCellGroups.map((group) => group.id),
            )
          : Future<void>.value();
      final planFuture = debugDevotionalFetchPlan != null
          ? debugDevotionalFetchPlan!()
          : _db.fetchPlan();
      final memberFuture = debugDevotionalFetchMember != null
          ? debugDevotionalFetchMember!(user.id)
          : _db.fetchMember(user.id);
      final plan = await planFuture;
      final member = await memberFuture;
      final optedIn = member?.optedIn == true;
      var canStart = DevotionalAccess.canStart(
        user: user,
        guest: false,
        belongsToCellGroup: false,
        listedLeader: listedLeader,
      );
      if (!optedIn) {
        await rosterFuture;
        final memberGroups = CellGroupRosterCache.groupsForUser(
          user: user,
          catalogue: appContext.allCellGroups,
        );
        canStart = DevotionalAccess.canStart(
          user: user,
          guest: false,
          belongsToCellGroup: memberGroups.isNotEmpty,
          listedLeader: listedLeader,
        );
      }
      DevotionalDay? day;
      DevotionalProgress? todayProgress;
      if (optedIn) {
        day = debugDevotionalFetchDay != null
            ? await debugDevotionalFetchDay!(_today)
            : await _db.fetchDay(_today);
        final progress = debugDevotionalFetchProgress != null
            ? await debugDevotionalFetchProgress!(
                userId: user.id,
                dates: [_today],
              )
            : await _db.fetchProgressInWindow(
                userId: user.id,
                dates: [_today],
              );
        todayProgress = progress[_today];
      }
      if (!mounted || generation != _loadGeneration) return;
      DevotionalSessionCache.putPlan(plan);
      DevotionalSessionCache.putMember(member);
      DevotionalSessionCache.putCanStart(canStart);
      if (optedIn && day != null) {
        DevotionalSessionCache.putDay(_today, day);
      }
      final latest = Provider.of<AppContext>(context, listen: false);
      if (latest.isCurrentUserGuest) {
        setState(() => _loading = false);
        return;
      }
      setState(() {
        _canStart = canStart;
        _optedIn = optedIn;
        _reminderEnabled = member?.reminderEnabled == true;
        _reminderTime =
            member?.reminderTime ?? DevotionalReminder.defaultTime;
        _plan = plan;
        _day = day;
        _todayProgress = todayProgress;
        _loading = false;
        _error = null;
      });
    } catch (error, stack) {
      if (!mounted || generation != _loadGeneration) return;
      setState(() {
        _error = LoadFailure.capture(error, stack);
        _loading = false;
      });
    }
  }

  Future<void> _optIn() async {
    setState(() => _saving = true);
    try {
      if (debugDevotionalOptIn != null) {
        await debugDevotionalOptIn!();
      } else {
        await _functions.optInDevotional();
      }
      if (!mounted) return;
      Provider.of<AppContext>(context, listen: false)
          .analytics
          .logDevotionalOptIn();
      DevotionalSessionCache.invalidateMember();
      await _load();
    } catch (error) {
      if (!mounted) return;
      DialogManager.showSnackBar(
        context: context,
        message: '$error',
        isError: true,
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _saveReminder({
    required bool enabled,
    required String time,
  }) async {
    final clock = DevotionalReminder.normalizeTime(time);
    setState(() => _saving = true);
    try {
      if (enabled && debugDevotionalSaveReminder == null && mounted) {
        final appContext = Provider.of<AppContext>(context, listen: false);
        try {
          await NotificationPermissionPrompt.maybePromptAfterAuth(
            context: context,
            prefs: appContext.sharedPref,
            authId: appContext.currentUser.authID,
          );
        } catch (error) {
          debugPrint(
            'Devotional reminder permission prompt failed: $error',
          );
        }
      }
      if (debugDevotionalSaveReminder != null) {
        await debugDevotionalSaveReminder!(enabled: enabled, time: clock);
      } else {
        await _functions.setDevotionalReminder(
          enabled: enabled,
          time: clock,
        );
      }
      if (!mounted) return;
      Provider.of<AppContext>(context, listen: false)
          .analytics
          .logDevotionalReminder(enabled: enabled);
      final previous = DevotionalSessionCache.member;
      if (previous != null) {
        DevotionalSessionCache.putMember(
          DevotionalMember(
            userId: previous.userId,
            authId: previous.authId,
            optedInAt: previous.optedInAt,
            noteReaderAuthIds: previous.noteReaderAuthIds,
            reminderEnabled: enabled,
            reminderTime: clock,
          ),
        );
      }
      setState(() {
        _reminderEnabled = enabled;
        _reminderTime = clock;
      });
    } catch (error) {
      if (!mounted) return;
      DialogManager.showSnackBar(
        context: context,
        message: '$error',
        isError: true,
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _pickReminderTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: DevotionalReminder.timeOfDay(_reminderTime),
      builder: (context, child) {
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
          child: child ?? const SizedBox.shrink(),
        );
      },
    );
    if (picked == null || !mounted) return;
    await _saveReminder(
      enabled: true,
      time: DevotionalReminder.fromTimeOfDay(picked),
    );
  }

  String _statusLabel(AppLocalizations l10n) {
    if (_todayProgress?.submitted == true) return l10n.devotionalsSubmitted;
    if (_todayProgress?.started == true) return l10n.devotionalsDraft;
    return l10n.devotionalsNotStarted;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    context.select((AppContext c) => c.sessionEpoch);
    final appContext = Provider.of<AppContext>(context, listen: false);
    final wide = ResponsiveLayout.isWideScreenOf(context);
    final bottomInset = ShellNavScroll.listBottomInset(
      wide: wide,
      bottomPadding: MediaQuery.paddingOf(context).bottom,
    );

    if (appContext.isCurrentUserGuest) {
      return _scroll(
        bottomInset: bottomInset,
        children: [
          _hero(context),
          const SizedBox(height: 24),
          AppEmptyState(
            icon: Icons.menu_book_outlined,
            title: l10n.devotionalsOverviewGuestTitle,
            body: l10n.devotionalsOverviewGuestBody,
            action: FilledButton(
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const GuestRegistrationPage(),
                  ),
                );
              },
              child: Text(l10n.devotionalsOverviewSignIn),
            ),
          ),
          const SizedBox(height: 16),
          _teachingCard(l10n),
        ],
      );
    }

    if (_loading) {
      return LoadProgressBody(
        message: l10n.devotionalsOverviewLoading,
        completedSteps: 0,
        totalSteps: 1,
      );
    }
    if (_error != null) {
      return LoadProgressBody(
        message: l10n.devotionalsOverviewLoading,
        completedSteps: 0,
        totalSteps: 1,
        error: _error,
        onRetry: _load,
      );
    }

    final user = appContext.currentUser;
    if (!DevotionalAccess.showsJournal(
      guest: false,
      profileActive: user.isProfileActive,
      placeholder: user.isPlaceholder,
    )) {
      return _scroll(
        bottomInset: bottomInset,
        children: [
          _hero(context),
          const SizedBox(height: 24),
          AppEmptyState(
            icon: Icons.menu_book_outlined,
            title: l10n.devotionalsUnavailableTitle,
            body: l10n.devotionalsUnavailableBody,
          ),
          const SizedBox(height: 16),
          _teachingCard(l10n),
        ],
      );
    }

    return _scroll(
      bottomInset: bottomInset,
      children: [
        _hero(context),
        const SizedBox(height: 24),
        if (!_optedIn)
          AppEmptyState(
            icon: Icons.menu_book_outlined,
            title: _canStart
                ? l10n.devotionalsOptInTitle
                : l10n.devotionalsNeedGroupTitle,
            body: _canStart
                ? l10n.devotionalsOptInBody
                : l10n.devotionalsNeedGroupBody,
            action: _canStart
                ? FilledButton(
                    onPressed: _saving ? null : _optIn,
                    child: Text(l10n.devotionalsOptInAction),
                  )
                : null,
          )
        else ...[
          _chapterCard(l10n),
          const SizedBox(height: 16),
          _statusCard(l10n),
          const SizedBox(height: 16),
          _reminderCard(l10n),
        ],
        if (DevotionalAccess.showsLeaderReview(
          user: user,
          guest: false,
          groups: appContext.allCellGroups,
        )) ...[
          const SizedBox(height: 16),
          _reviewCard(l10n),
        ],
        if (user.canManageVolunteers) ...[
          const SizedBox(height: 16),
          _manageCard(l10n),
        ],
        const SizedBox(height: 16),
        _teachingCard(l10n),
      ],
    );
  }

  Widget _scroll({
    required double bottomInset,
    required List<Widget> children,
  }) {
    return ResponsiveContent(
      child: ListView(
        padding: EdgeInsets.fromLTRB(16, 8, 16, 32 + bottomInset),
        children: children,
      ),
    );
  }

  Widget _hero(BuildContext context) {
    return LandingPhotoBand.hero(
      imageUrl: LandingPhotoUrls.devotionalsLanding,
      height: LandingPhotoBand.landingHeroHeightOf(context),
      alignment: Alignment.center,
    );
  }

  Widget _chapterCard(AppLocalizations l10n) {
    final day = _day;
    final plan = _plan;
    if (plan == null) {
      return InfoSectionCard(
        icon: Icons.menu_book_outlined,
        title: l10n.devotionalsPlanMissingTitle,
        content: Text(l10n.devotionalsPlanMissingBody),
      );
    }
    if (DevotionalLondonDate.daysBetween(_today, plan.startDate) > 0) {
      return InfoSectionCard(
        icon: Icons.menu_book_outlined,
        title: l10n.devotionalsTitle,
        content: Text(l10n.devotionalsPlanStartsOn(_formatDate(plan.startDate))),
      );
    }
    if (day == null || day.chapterRef == null) {
      return InfoSectionCard(
        icon: Icons.menu_book_outlined,
        title: l10n.devotionalsToday,
        content: Text(l10n.devotionalsChapterNotReady),
      );
    }
    final reference = day.reference;
    return InfoSectionCard(
      icon: Icons.menu_book_outlined,
      title: reference,
      subtitle: l10n.devotionalsToday,
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FilledButton(
            onPressed: widget.onOpenJournal,
            child: Text(l10n.devotionalsReadChapter(reference)),
          ),
        ],
      ),
    );
  }

  Widget _statusCard(AppLocalizations l10n) {
    return InfoSectionCard(
      icon: Icons.edit_note_outlined,
      title: l10n.devotionalsOverviewTodayStatus,
      subtitle: _statusLabel(l10n),
      content: Align(
        alignment: Alignment.centerLeft,
        child: TextButton(
          onPressed: widget.onOpenJournal,
          child: Text(l10n.devotionalsOverviewOpenJournal),
        ),
      ),
    );
  }

  Widget _reminderCard(AppLocalizations l10n) {
    return InfoSectionCard(
      icon: Icons.notifications_outlined,
      title: l10n.devotionalsReminderTitle,
      subtitle: _reminderEnabled
          ? l10n.devotionalsReminderOn(_reminderTime)
          : l10n.devotionalsReminderOff,
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.devotionalsReminderHelp,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: Switch(
              value: _reminderEnabled,
              onChanged: _saving
                  ? null
                  : (value) => _saveReminder(
                        enabled: value,
                        time: _reminderTime,
                      ),
            ),
          ),
          if (_reminderEnabled) ...[
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: _saving ? null : _pickReminderTime,
              child: Text(l10n.devotionalsReminderTime(_reminderTime)),
            ),
          ],
        ],
      ),
    );
  }

  Widget _reviewCard(AppLocalizations l10n) {
    return InfoSectionCard(
      icon: Icons.calendar_view_week_outlined,
      title: l10n.devotionalsReviewTitle,
      subtitle: l10n.devotionalsReviewSubtitle,
      content: Align(
        alignment: Alignment.centerLeft,
        child: TextButton(
          onPressed: () {
            Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const DevotionalReviewPage(),
              ),
            );
          },
          child: Text(l10n.devotionalsReviewOpen),
        ),
      ),
    );
  }

  Widget _manageCard(AppLocalizations l10n) {
    return InfoSectionCard(
      icon: Icons.tune_rounded,
      title: l10n.devotionalsManageTitle,
      subtitle: l10n.devotionalsManageSubtitle,
      content: Align(
        alignment: Alignment.centerLeft,
        child: TextButton(
          onPressed: () {
            Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const DevotionalManagePage(),
              ),
            );
          },
          child: Text(l10n.devotionalsManageTitle),
        ),
      ),
    );
  }

  Widget _teachingCard(AppLocalizations l10n) {
    return InfoSectionCard(
      icon: Icons.info_outline,
      title: l10n.devotionalsOverviewTeaching,
      content: Align(
        alignment: Alignment.centerLeft,
        child: TextButton(
          onPressed: () => AppLinks.openInfo(context, id: 'devotionals'),
          child: Text(l10n.devotionalsOverviewTeaching),
        ),
      ),
    );
  }

  String _formatDate(String iso) {
    final parsed = DevotionalLondonDate.parseIso(iso);
    if (parsed == null) return iso;
    return DateFormat.MMMEd().format(
      DateTime(parsed.year, parsed.month, parsed.day),
    );
  }
}
