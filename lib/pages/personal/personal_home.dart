import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../firebase/auth_manager.dart';
import '../../firebase/db_managers/everyone_db_manager.dart';
import '../../models/event/event_head.dart';
import '../../models/user_role_assignment.dart';
import '../../utility/app_context.dart';
import '../../utility/user_schedule_service.dart';
import '../../utility/notifications/web_notification_lifecycle.dart';
import '../../utility/pwa_install_service.dart';
import '../../utility/dialog_manager.dart';
import '../../utility/devotional_access.dart';
import '../../utility/devotional_session_cache.dart';
import '../../utility/personal_hub_layout.dart';
import '../../utility/responsive_layout.dart';
import '../../utility/shell_nav_scroll.dart';
import '../../utility/schedule_heads.dart';
import '../../utility/survey_todo_cache.dart';
import '../../widgets/personal/add_to_home_screen_dialog.dart';
import '../../widgets/personal/personal_action_section.dart';
import '../../widgets/personal/personal_admin_section.dart';
import '../../widgets/personal/personal_for_you_section.dart';
import '../../widgets/personal/personal_logout_section.dart';
import '../../widgets/personal/personal_people_section.dart';
import '../../widgets/personal/personal_profile_card.dart';
import '../../widgets/personal/personal_schedule_panels.dart';
import '../../widgets/personal/personal_settings_entry.dart';
import '../../widgets/personal/personal_devotionals_section.dart';
import '../../widgets/personal/personal_surveys_section.dart';
import '../events/edit_shared_media_folders_page.dart';
import '../events/post_templates/view_templates_page.dart';
import 'guest_registration_page.dart';
import 'login_page.dart';
import 'devotional_manage_page.dart';
import 'manage_user_locations_page.dart';
import 'notification_schedules_page.dart';
import 'season_programmes/season_programmes_page.dart';

class PersonalHome extends StatefulWidget {
  const PersonalHome({
    super.key,
    required this.appContext,
    this.onBrowseCellGroups,
  });
  final AppContext appContext;
  final VoidCallback? onBrowseCellGroups;

  @override
  State<PersonalHome> createState() => _PersonalHomeState();
}

class _PersonalHomeState extends State<PersonalHome> {
  static const String _ctrimLogo = 'assets/images/ctrim_logo.png';
  final UserScheduleService _scheduleService = UserScheduleService();
  bool _loadingScheduleRoles = false;
  final Map<String, EventHead> _scheduleExtraHeads = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _ensureCurrentUserScheduleRolesLoaded();
      _refreshSurveyTodo();
      if (!kIsWeb) return;
      if (PwaInstallService.instance.isInstalled) return;
      if (widget.appContext.sharedPref.hasSeenPwaHomeScreenPrompt) return;
      _showAddToHomeScreenDialog();
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    context.select((AppContext c) => (c.sessionEpoch, c.headsEpoch));
    final appContext = widget.appContext;

    return LayoutBuilder(
      builder: (context, constraints) {
        final double contentWidth = constraints.maxWidth;
        final bool isWideScreen = ResponsiveLayout.isWideScreenOf(context);
        final double maxWidth = ResponsiveLayout.maxContentWidth(contentWidth);
        final double horizontalPadding = isWideScreen
            ? ((contentWidth - maxWidth) / 2).clamp(16.0, double.infinity)
            : 16.0;
        final double bottomInset = ShellNavScroll.listBottomInset(
          wide: isWideScreen,
          bottomPadding: MediaQuery.paddingOf(context).bottom,
        );

        return CustomScrollView(
          slivers: [
            SliverAppBar.large(
              title: Text(
                'Personal',
                style: theme.textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              centerTitle: false,
              backgroundColor: colorScheme.surface,
              surfaceTintColor: colorScheme.surfaceTint,
              leading: Container(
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
                    _ctrimLogo,
                    fit: BoxFit.contain,
                    height: kToolbarHeight,
                    errorBuilder: (context, error, stackTrace) => Container(
                      decoration: BoxDecoration(
                        color: colorScheme.primaryContainer,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        Icons.church_rounded,
                        color: colorScheme.primary,
                        size: 24,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            SliverPadding(
              padding: EdgeInsets.fromLTRB(
                  horizontalPadding, 8, horizontalPadding, 32 + bottomInset),
              sliver: SliverToBoxAdapter(
                child: Align(
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: maxWidth),
                    child: _buildBody(appContext, wide: isWideScreen),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildBody(AppContext appContext, {required bool wide}) {
    final sections = PersonalHubLayout.sections(
      guest: appContext.isCurrentUserGuest,
      wide: wide,
    );
    final gap = wide ? 28.0 : 24.0;
    final children = <Widget>[];

    for (final section in sections) {
      final child = _sectionWidget(section, appContext, wide: wide);
      if (child == null) continue;
      if (children.isNotEmpty) {
        children.add(SizedBox(height: gap));
      }
      children.add(child);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    );
  }

  Widget? _sectionWidget(
    PersonalHubSection section,
    AppContext appContext, {
    required bool wide,
  }) {
    final actionLayout =
        wide ? PersonalActionLayout.iconGrid : PersonalActionLayout.groupedList;
    final actionColumns =
        MediaQuery.sizeOf(context).width >= ResponsiveLayout.desktop ? 3 : 2;

    switch (section) {
      case PersonalHubSection.profile:
        return PersonalProfileCard(appContext: appContext, wide: wide);
      case PersonalHubSection.surveys:
        if (!PersonalHubLayout.showSurveys(
          guest: appContext.isCurrentUserGuest,
          profileActive: appContext.currentUser.isProfileActive,
          placeholder: appContext.currentUser.isPlaceholder,
        )) {
          return null;
        }
        return const PersonalSurveysSection();
      case PersonalHubSection.devotionals:
        if (!PersonalHubLayout.showDevotionals(
          guest: appContext.isCurrentUserGuest,
          profileActive: appContext.currentUser.isProfileActive,
          placeholder: appContext.currentUser.isPlaceholder,
        )) {
          return null;
        }
        return PersonalDevotionalsSection(
          showReview: DevotionalAccess.showsLeaderReview(
            user: appContext.currentUser,
            guest: appContext.isCurrentUserGuest,
            groups: appContext.allCellGroups,
          ),
          showManage: appContext.currentUser.canManageVolunteers,
        );
      case PersonalHubSection.forYou:
        return PersonalForYouSection(
          appContext: appContext,
          layout: actionLayout,
          gridColumns: actionColumns,
          onSignIn: _onRegisterAccountClick,
        );
      case PersonalHubSection.peopleAndTeams:
        return PersonalPeopleSection(
          appContext: appContext,
          layout: actionLayout,
          gridColumns: actionColumns,
        );
      case PersonalHubSection.schedules:
        return PersonalSchedulePanels(
          appContext: appContext,
          extraHeads: _scheduleExtraHeads,
          wide: wide,
          onBrowseCellGroups: widget.onBrowseCellGroups,
        );
      case PersonalHubSection.adminTools:
        final showAdmin = appContext.currentUser.canManagePostTemplates ||
            appContext.currentUser.canManageVolunteers;
        if (!showAdmin) return null;
        return PersonalAdminSection(
          appContext: appContext,
          onViewTemplates: _openViewTemplatesClick,
          onManageUserLocations: _openManageUserLocationsClick,
          onNotificationSchedules: _openNotificationSchedulesClick,
          onSeasonProgrammes: _openSeasonProgrammesClick,
          onSharedMediaFolders: _openSharedMediaFoldersClick,
          onManageDevotionals: _openManageDevotionalsClick,
        );
      case PersonalHubSection.settings:
        return const PersonalSettingsEntry();
      case PersonalHubSection.signOut:
        return PersonalLogoutSection(onLogout: _onLogoutClick);
    }
  }

  void _refreshSurveyTodo() {
    if (widget.appContext.isCurrentUserGuest) {
      SurveyTodoCache.instance.clear();
      DevotionalSessionCache.clear();
      return;
    }
    final authId = AuthManager().currentAuthUIDOrNull ?? '';
    SurveyTodoCache.instance.refresh(
      authId: authId,
      userId: widget.appContext.currentUser.id,
    );
  }

  void _showAddToHomeScreenDialog() {
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (_) => const AddToHomeScreenDialog(),
    ).then((_) {
      widget.appContext.sharedPref.setHasSeenPwaHomeScreenPrompt();
    });
  }

  void _onLogoutClick() async {
    final confirmed = await DialogManager.showConfirmationDialog(
      context: context,
      title: 'Sign Out',
      content: 'Are you sure you want to sign out of your account?',
      confirmText: 'Sign Out',
      cancelText: 'Cancel',
      icon: Icons.logout_rounded,
      isDestructive: true,
    );

    if (confirmed) {
      if (!mounted) return;

      final signedOut = await DialogManager.runWithSteppedProgressDialog(
        context: context,
        title: 'Signing Out',
        initialMessage: 'Removing notification token…',
        errorTitle: 'Could not sign out',
        action: (onProgress) async {
          widget.appContext.analytics.logLogout();
          await _logout(onProgress);
        },
      );
      if (!mounted || !signedOut) return;
      SurveyTodoCache.instance.clear();
      DevotionalSessionCache.clear();
      Navigator.of(context)
          .push(MaterialPageRoute(builder: (_) => const LoginPage()))
          .then((_) {
        setState(() {});
      });
    }
  }

  Future<void> _logout(LoadProgressReporter onProgress) async {
    const total = 3;
    final AuthManager authManager = AuthManager();
    final EveryoneDBManager everyoneDBManager = EveryoneDBManager();
    final token = widget.appContext.sharedPref.fcmToken;
    debugPrint('token to remove is $token');

    onProgress(
        completed: 0, total: total, message: 'Removing notification token…');
    if (kIsWeb && token.isNotEmpty) {
      await WebNotificationLifecycle()
          .unregister(authId: authManager.currentAuthUID, token: token);
    } else if (token.isNotEmpty) {
      await everyoneDBManager.removeTokenForAuthID(
          authManager.currentAuthUID, token);
    }

    onProgress(completed: 1, total: total, message: 'Clearing local session…');
    widget.appContext.sharedPref.clearCreds();
    widget.appContext.setUserToGuest();
    widget.appContext.sharedPref.setLoggedOut(true);

    onProgress(completed: 2, total: total, message: 'Signing out…');
    await authManager.signOut();
  }

  Future<void> _ensureCurrentUserScheduleRolesLoaded() async {
    if (widget.appContext.isCurrentUserGuest) return;
    if (widget.appContext.currentUser.roles != null) return;
    if (_loadingScheduleRoles) return;

    setState(() => _loadingScheduleRoles = true);
    try {
      final user = widget.appContext.currentUser;
      final roles = await _scheduleService.fetchRoles(user.id);
      user.setRoles(roles);
      final extra = await ScheduleHeads.fetchMissing(
        postIDs: roles.map((role) => role.postID),
        knownHeads: [
          ...widget.appContext.eventHeads,
          ..._scheduleExtraHeads.values,
        ],
      );
      if (extra.isNotEmpty) {
        _scheduleExtraHeads.addAll(extra);
      }
      await _scheduleService.pruneStaleRoles(
        user: user,
        eventHeads: ScheduleHeads.merge(
          sessionHeads: widget.appContext.eventHeads,
          extraHeads: _scheduleExtraHeads,
        ),
      );
      if (!mounted) return;
      widget.appContext
          .setCurrentUserRoles(List<UserRoleAssignment>.from(user.roles!));
    } catch (e, st) {
      debugPrint('Could not preload schedule roles: $e\n$st');
    } finally {
      if (mounted) {
        setState(() => _loadingScheduleRoles = false);
      }
    }
  }

  void _openViewTemplatesClick() {
    Navigator.push(
        context, MaterialPageRoute(builder: (_) => const ViewTemplatesPage()));
  }

  void _openSharedMediaFoldersClick() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const EditSharedMediaFoldersPage(),
      ),
    );
  }

  void _openManageUserLocationsClick() {
    Navigator.push(context,
        MaterialPageRoute(builder: (_) => const ManageUserLocationsPage()));
  }

  void _openNotificationSchedulesClick() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const NotificationSchedulesPage()),
    );
  }

  void _openSeasonProgrammesClick() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const SeasonProgrammesPage()),
    );
  }

  void _openManageDevotionalsClick() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const DevotionalManagePage()),
    );
  }

  void _onRegisterAccountClick() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const GuestRegistrationPage(),
      ),
    ).then((_) {
      if (mounted) {
        setState(() {});
      }
    });
  }
}
