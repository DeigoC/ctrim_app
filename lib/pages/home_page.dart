import 'dart:io' show Platform;

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';
import 'package:universal_html/html.dart' as html;
import '../firebase/auth_manager.dart';
import '../firebase/db_managers/event_db_manager.dart';
import '../firebase/db_managers/user_db_manager.dart';
import '../models/event/event_head.dart';
import '../utility/app_analytics.dart';
import '../utility/app_context.dart';
import '../utility/event_context.dart';
import '../utility/cache/directory_cache.dart';
import '../utility/cache/local_data_manager.dart';
import '../utility/network_image_helper.dart';
import '../utility/responsive_layout.dart';
import '../utility/shell_nav_scroll.dart';
import '../utility/notifications/web_notification_lifecycle.dart';
import '../utility/notifications/notification_subscription_service.dart';
import '../utility/app_links.dart';
import '../utility/notifications/web_notification_deep_link.dart';
import '../utility/devotional_session_cache.dart';
import '../utility/survey_todo_cache.dart';
import '../src/localization/app_localizations.dart';
import '../src/theme/app_theme.dart';
import '../widgets/common/app_dialog.dart';
import '../widgets/personal/personal_nav_icon.dart';
import 'events/post_templates/select_post_template_page.dart';
import 'events/events_home.dart';
import 'cell_groups/cell_groups_home.dart';
import 'devotionals/devotionals_home.dart';
import 'donations/donations_page.dart';
import 'information/information_home.dart';
import 'personal/personal_home.dart';

class HomePage extends StatefulWidget {
  const HomePage({
    super.key,
    required this.tabIndex,
    this.devotionalsSection = 0,
    this.journalDate,
  });

  /// Shell tab from the address (`AppLinks.bulletinTab` … `donationsTab`).
  final int tabIndex;

  /// Devotionals Overview (0) or Journal (1).
  final int devotionalsSection;

  /// London date when Journal is open on `/devotionals/journal/:date`.
  final String? journalDate;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _NavDestination {
  const _NavDestination({required this.icon, required this.label});

  final IconData icon;
  final String label;
}

class _HomePageState extends State<HomePage>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  static const List<_NavDestination> _destinations = [
    _NavDestination(icon: Icons.library_books, label: 'Bulletin'),
    _NavDestination(icon: Icons.church, label: 'CTRIM'),
    _NavDestination(icon: Icons.groups, label: 'Cell Groups'),
    _NavDestination(icon: Icons.menu_book_outlined, label: 'Devotionals'),
    _NavDestination(icon: Icons.person, label: 'Personal'),
    _NavDestination(
      icon: Icons.volunteer_activism_outlined,
      label: 'Donations',
    ),
  ];

  static const String _personalLabel = 'Personal';
  static const int _ctrimIndex = 1;
  static const double _iconRailWidth = 80;
  static const double _labeledRailWidth = 220;

  late final TabController _informationTabController;
  late final TabController _cellGroupsTabController;
  late final TabController _devotionalsTabController;
  late int _selectedIndex;
  bool _phoneNavVisible = true;
  String? _loggedShellScreen;

  late final AppContext _appContext;
  bool _localPostCleanupStarted = false;
  final ScrollController _postsScrollController = ScrollController(),
      _informationScrollController = ScrollController(),
      _cellGroupsScrollController = ScrollController(),
      _devotionalsScrollController = ScrollController();

  @override
  void initState() {
    // * initial setup of data
    _appContext = Provider.of<AppContext>(context, listen: false);
    WidgetsBinding.instance.addObserver(this);

    // The address is the source of truth. `/` already redirected to the
    // startup tab before this page was built.
    _selectedIndex = widget.tabIndex;

    _informationTabController = TabController(
      length: InformationHome.sections.length,
      vsync: this,
    );
    _informationTabController.addListener(_onInformationSectionChanged);
    _cellGroupsTabController = TabController(length: 2, vsync: this);
    _cellGroupsTabController.addListener(_onCellGroupsSectionChanged);
    _devotionalsTabController = TabController(
      length: 2,
      vsync: this,
      initialIndex: widget.devotionalsSection.clamp(0, 1),
    );
    _devotionalsTabController.addListener(_onDevotionalsSectionChanged);
    _logShellScreen();
    _appContext.sharedPref.setPostRefreshTime();
    _setupCloudOnMessage();
    _setupWebNotificationListeners();

    // Show first-open welcome dialog before any web token registration.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkIfFirstOpen();
      _refreshSurveyTodo();
    });

    // * periodic and non-periodic local maintenance
    if (_appContext.sharedPref.canRefreshUserImages) {
      _performUserImageCache();
      _scheduleLocalPostCleanup();
      _appContext.sharedPref.setUserImageRefreshTime();
    }

    super.initState();
  }

  void _setupWebNotificationListeners() {
    if (!kIsWeb || _appContext.isCurrentUserGuest) return;

    final authID = AuthManager().currentAuthUID;
    if (authID.isEmpty) return;

    WebNotificationLifecycle().listenForTokenRefresh(
      authId: authID,
      onTokenSaved: _appContext.sharedPref.saveFCMToken,
      prefs: _appContext.sharedPref,
      webAuthId: authID,
    );
  }

  void _registerWebNotificationsIfNeeded() {
    if (!kIsWeb || _appContext.isCurrentUserGuest) return;

    final authID = AuthManager().currentAuthUID;
    if (authID.isEmpty) return;

    // Await register (it reconciles topics once a token exists).
    WebNotificationLifecycle()
        .register(
      authId: authID,
      onTokenSaved: _appContext.sharedPref.saveFCMToken,
      prefs: _appContext.sharedPref,
      webAuthId: authID,
    )
        .then((_) {
      // Native + any edge case where register skipped reconcile.
      return _reconcileNotificationSubscriptions();
    });
  }

  Future<void> _reconcileNotificationSubscriptions() async {
    if (_appContext.isCurrentUserGuest || _appContext.sharedPref.loggedOut)
      return;

    final authID = kIsWeb ? AuthManager().currentAuthUID : null;
    if (kIsWeb && (authID == null || authID.isEmpty)) return;

    await NotificationSubscriptionService().reconcile(
      prefs: _appContext.sharedPref,
      webAuthId: authID,
    );
  }

  @override
  void didChangeAppLifecycleState(final AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      DirectoryCacheCoordinator.instance.revalidate(app: _appContext);
    }
  }

  @override
  void didUpdateWidget(covariant HomePage oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Browser back/forward and a shared link update the route, not setState.
    if (widget.tabIndex != _selectedIndex) {
      _selectedIndex = widget.tabIndex;
      _phoneNavVisible = true;
      _logShellScreen();
    }
    if (widget.devotionalsSection != _devotionalsTabController.index) {
      _devotionalsTabController.index = widget.devotionalsSection.clamp(0, 1);
    }
  }

  void _scheduleLocalPostCleanup() {
    if (_localPostCleanupStarted) return;
    if (!_appContext.eventHeadsSettled) {
      _appContext.addListener(_onAppContextForLocalPostCleanup);
      return;
    }
    _localPostCleanupStarted = true;
    _removeLocallySavedPosts();
  }

  void _onAppContextForLocalPostCleanup() {
    if (!_appContext.eventHeadsSettled) return;
    _appContext.removeListener(_onAppContextForLocalPostCleanup);
    if (!mounted || _localPostCleanupStarted) return;
    _localPostCleanupStarted = true;
    _removeLocallySavedPosts();
  }

  @override
  void dispose() {
    _appContext.removeListener(_onAppContextForLocalPostCleanup);
    WidgetsBinding.instance.removeObserver(this);
    _informationTabController.removeListener(_onInformationSectionChanged);
    _informationTabController.dispose();
    _cellGroupsTabController.removeListener(_onCellGroupsSectionChanged);
    _cellGroupsTabController.dispose();
    _devotionalsTabController.removeListener(_onDevotionalsSectionChanged);
    _devotionalsTabController.dispose();
    _postsScrollController.dispose();
    _informationScrollController.dispose();
    _cellGroupsScrollController.dispose();
    _devotionalsScrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false, // safety for the first session
      child: LayoutBuilder(
        builder: (context, constraints) {
          final useRail = ResponsiveLayout.isWideScreen(constraints.maxWidth);
          final nestCtrimSections =
              constraints.maxWidth >= ResponsiveLayout.desktop;
          return Scaffold(
            extendBody: !useRail,
            body: useRail
                ? _buildWideBody(nestCtrimSections: nestCtrimSections)
                : _buildPhoneBody(),
            floatingActionButton: _selectedIndex == 0
                ? _PhoneChromeSlide(
                    visible: useRail || _phoneNavVisible,
                    child: const _AddPostFab(),
                  )
                : null,
            bottomNavigationBar: useRail ? null : _buildBottomNavigationBar(),
          );
        },
      ),
    );
  }

  Widget _buildWideBody({required bool nestCtrimSections}) {
    final l10n = AppLocalizations.of(context)!;
    return Row(
      children: [
        _ShellNavRail(
          destinations: _destinations,
          selectedIndex: _selectedIndex,
          personalLabel: _personalLabel,
          donationsIndex: AppLinks.donationsTab,
          nestSections: nestCtrimSections,
          groups: [
            _NavSectionGroup(
              destinationIndex: _ctrimIndex,
              sections: InformationHome.sections,
              selectedSection: _informationTabController.index,
              onSectionSelected: _selectCtrimSection,
            ),
            _NavSectionGroup(
              destinationIndex: 2,
              sections: [
                (
                  label: l10n.cellGroupsTabOverview,
                  icon: Icons.info_outline,
                ),
                (label: l10n.cellGroupsTabGroups, icon: Icons.groups),
              ],
              selectedSection: _cellGroupsTabController.index,
              onSectionSelected: _selectCellGroupSection,
            ),
            _NavSectionGroup(
              destinationIndex: AppLinks.devotionalsTab,
              sections: [
                (
                  label: l10n.devotionalsTabOverview,
                  icon: Icons.info_outline,
                ),
                (
                  label: l10n.devotionalsTabJournal,
                  icon: Icons.menu_book_outlined,
                ),
              ],
              selectedSection: _devotionalsTabController.index,
              onSectionSelected: _selectDevotionalSection,
            ),
          ],
          onDestinationSelected: _onNavigationItemTap,
          width: nestCtrimSections ? _labeledRailWidth : _iconRailWidth,
        ),
        const VerticalDivider(width: 1),
        Expanded(child: _buildFadingBody()),
      ],
    );
  }

  void _onInformationSectionChanged() {
    if (_informationTabController.indexIsChanging) return;
    _logShellScreen();
    if (mounted) setState(() {});
  }

  void _onCellGroupsSectionChanged() {
    if (_cellGroupsTabController.indexIsChanging) return;
    _logShellScreen();
    if (mounted) setState(() {});
  }

  void _onDevotionalsSectionChanged() {
    if (_devotionalsTabController.indexIsChanging) return;
    _syncDevotionalsAddress();
    _logShellScreen();
    if (mounted) setState(() {});
  }

  void _syncDevotionalsAddress() {
    if (_selectedIndex != AppLinks.devotionalsTab) return;
    final router = GoRouter.maybeOf(context);
    if (router == null) return;
    final path = router.state.uri.path;
    final section = _devotionalsTabController.index;
    if (section == 0) {
      if (path != AppLinks.devotionalsPath) {
        router.go(AppLinks.devotionalsPath);
      }
      return;
    }
    final journalPath = (widget.journalDate ?? '').trim().isEmpty
        ? AppLinks.devotionalsJournalPath
        : AppLinks.devotionalsJournalDayPath(widget.journalDate!.trim());
    if (path != journalPath &&
        AppLinks.devotionalsSectionForPath(path) != 1) {
      router.go(journalPath);
    }
  }

  void _logShellScreen() {
    final name = AppAnalytics.homeScreenName(
      destinationIndex: _selectedIndex,
      ctrimSection: _informationTabController.index,
      cellGroupsSection: _cellGroupsTabController.index,
      devotionalsSection: _devotionalsTabController.index,
    );
    if (name == _loggedShellScreen) return;
    _loggedShellScreen = name;
    _appContext.analytics.logHome(
      destinationIndex: _selectedIndex,
      ctrimSection: _informationTabController.index,
      cellGroupsSection: _cellGroupsTabController.index,
      devotionalsSection: _devotionalsTabController.index,
    );
  }

  void _selectCtrimSection(int section) {
    _selectNestedSection(
      destinationIndex: _ctrimIndex,
      section: section,
      controller: _informationTabController,
    );
  }

  void _selectCellGroupSection(int section) {
    _selectNestedSection(
      destinationIndex: 2,
      section: section,
      controller: _cellGroupsTabController,
    );
  }

  void _selectDevotionalSection(int section) {
    _selectNestedSection(
      destinationIndex: AppLinks.devotionalsTab,
      section: section,
      controller: _devotionalsTabController,
    );
    _syncDevotionalsAddress();
  }

  void _selectNestedSection({
    required int destinationIndex,
    required int section,
    required TabController controller,
  }) {
    if (_selectedIndex != destinationIndex) {
      _showHomeTab(destinationIndex, log: false);
    }
    if (!mounted) return;
    if (!_phoneNavVisible) {
      setState(() => _phoneNavVisible = true);
    }
    if (controller.index != section) {
      controller.animateTo(section);
    } else {
      _logShellScreen();
    }
  }

  Widget _buildBottomNavigationBar() {
    // Donations stays on the wide rail and About. Phone keeps the five
    // section tabs so that row is not crowded.
    return _PhoneChromeSlide(
      visible: _phoneNavVisible,
      child: _PhoneShellNav(
        destinations: _destinations,
        selectedIndex: _selectedIndex,
        personalLabel: _personalLabel,
        donationsIndex: AppLinks.donationsTab,
        onDestinationSelected: _onNavigationItemTap,
      ),
    );
  }

  Widget _buildPhoneBody() {
    // Hub lists paint behind the pill. Each list adds [ShellNavScroll.listBottomInset]
    // so the last item can still scroll clear of the bar.
    return NotificationListener<ScrollMetricsNotification>(
      onNotification: _onPhoneScrollMetrics,
      child: NotificationListener<ScrollNotification>(
        onNotification: _onPhoneScroll,
        child: _buildFadingBody(),
      ),
    );
  }

  bool _onPhoneScroll(ScrollNotification notification) {
    if (notification is! UserScrollNotification) return false;
    _applyPhoneNavVisibility(
      metrics: notification.metrics,
      scrollingTowardEnd: notification.direction == ScrollDirection.reverse,
      scrollingTowardStart: notification.direction == ScrollDirection.forward,
    );
    return false;
  }

  bool _onPhoneScrollMetrics(ScrollMetricsNotification notification) {
    final metrics = notification.metrics;
    if (metrics.axis != Axis.vertical) return false;
    if (metrics.maxScrollExtent >= ShellNavScroll.minScrollableExtent) {
      return false;
    }
    if (_phoneNavVisible) return false;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _phoneNavVisible) return;
      setState(() => _phoneNavVisible = true);
    });
    return false;
  }

  void _applyPhoneNavVisibility({
    required ScrollMetrics metrics,
    required bool scrollingTowardEnd,
    required bool scrollingTowardStart,
  }) {
    final visible = ShellNavScroll.visibleAfter(
      currentlyVisible: _phoneNavVisible,
      vertical: metrics.axis == Axis.vertical,
      pixels: metrics.pixels,
      maxScrollExtent: metrics.maxScrollExtent,
      scrollingTowardEnd: scrollingTowardEnd,
      scrollingTowardStart: scrollingTowardStart,
    );
    if (visible == _phoneNavVisible || !mounted) return;
    setState(() => _phoneNavVisible = visible);
  }

  Widget _buildFadingBody() {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 200),
      layoutBuilder: (currentChild, previousChildren) {
        return Stack(
          fit: StackFit.expand,
          children: [
            ...previousChildren,
            if (currentChild != null) currentChild,
          ],
        );
      },
      child: KeyedSubtree(
        key: ValueKey<int>(_selectedIndex),
        child: _buildSelectedBody(),
      ),
    );
  }

  Widget _buildSelectedBody() {
    if (_selectedIndex == AppLinks.bulletinTab) {
      return ViewEventsHome(
          scrollController: _postsScrollController,
          rebuildFunction: () {
            setState(() {
              // there's a potential that new posts have been added
            });
          });
    } else if (_selectedIndex == AppLinks.ctrimTab) {
      return InformationHome(
        tabController: _informationTabController,
        scrollController: _informationScrollController,
      );
    } else if (_selectedIndex == AppLinks.cellGroupsTab) {
      return CellGroupsHome(
        tabController: _cellGroupsTabController,
        scrollController: _cellGroupsScrollController,
      );
    } else if (_selectedIndex == AppLinks.devotionalsTab) {
      return DevotionalsHome(
        tabController: _devotionalsTabController,
        scrollController: _devotionalsScrollController,
        journalDate: widget.journalDate,
      );
    } else if (_selectedIndex == AppLinks.donationsTab) {
      return const DonationsPage();
    }
    return PersonalHome(
      appContext: _appContext,
      onBrowseCellGroups: () => _showHomeTab(AppLinks.cellGroupsTab),
    );
  }

  // * Logic

  void _showHomeTab(int index, {bool log = true}) {
    if (index == _selectedIndex) return;
    final path = AppLinks.homeTabPath(index);
    final router = GoRouter.of(context);
    if (router.state.uri.path != path) {
      router.go(path);
    }
    if (!mounted) return;
    setState(() {
      _selectedIndex = index;
      _phoneNavVisible = true;
    });
    if (log) _logShellScreen();
  }

  void _onNavigationItemTap(int index) {
    if (index != _selectedIndex) {
      _showHomeTab(index);
    } else {
      if (!_phoneNavVisible) {
        setState(() => _phoneNavVisible = true);
      }
      // scroll page to top
      if (index == 0) {
        _postsScrollController.animateTo(0,
            duration: const Duration(milliseconds: 300), curve: Curves.easeIn);
      } else if (index == 1) {
        _informationScrollController.animateTo(0,
            duration: const Duration(milliseconds: 300), curve: Curves.easeIn);
      } else if (index == 2) {
        _cellGroupsScrollController.animateTo(0,
            duration: const Duration(milliseconds: 300), curve: Curves.easeIn);
      } else if (index == AppLinks.devotionalsTab) {
        _devotionalsScrollController.animateTo(0,
            duration: const Duration(milliseconds: 300), curve: Curves.easeIn);
      }
    }
  }

  // * Commenting out just in case I need it again in the future
  // Future<void> _saveFCMToken() async {
  //   final MessagingManager messagingManager = MessagingManager();
  //   final token = await messagingManager.getToken();
  //   if (token != null) {
  //     debugPrint('token to save is $token');
  //     final String platform = kIsWeb ? 'Web' : Platform.operatingSystem;
  //     _appContext.sharedPref.saveFCMToken(token);
  //     final EveryoneDBManager everyoneDBManager = EveryoneDBManager();
  //     final AuthManager authManager = AuthManager();
  //     everyoneDBManager.addTokenForAuthID(authID: authManager.currentAuthUID, token: token, platform: platform);
  //   }
  // }

  void _checkIfFirstOpen() async {
    final appContext = Provider.of<AppContext>(context, listen: false);
    if (appContext.sharedPref.isFirstOpen) {
      // Show welcome dialog without notification pressure
      await showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) => AppDialog(
          icon: Icons.waving_hand_outlined,
          title: 'Welcome!',
          message:
              'Thanks for visiting the CTRIM app! Stay connected with the latest updates, events, and announcements from CTRIM Belfast.',
          actions: AppDialogActions(
            onConfirm: () => Navigator.pop(context),
            confirmLabel: 'Get Started',
          ),
        ),
      );

      appContext.sharedPref.nowOpened();
    }

    _registerWebNotificationsIfNeeded();
    if (!kIsWeb) {
      _reconcileNotificationSubscriptions();
    }
  }

  // not really something that can be tested at the moment. Requires a good amount of posts made
  // we want to see that post junk is removed when they are no longer being fetched
  // we should really be clearing up images from the cache directory as well!
  Future<void> _removeLocallySavedPosts() async {
    final LocalDataManager localDataManager = LocalDataManager();
    final List<String> postUIDs = await localDataManager.readPostTrack();
    final List<String> toDelete = List<String>.empty(growable: true);

    localDataManager.cleanupCache(_appContext.cacheDir!);

    for (final String postUID in postUIDs) {
      if (!_appContext.eventHeads.any((e) => e.id.compareTo(postUID) == 0)) {
        debugPrint('deleting post id: $postUID');
        toDelete.add(postUID);
        localDataManager.deletePostData(postUID);
      }
    }

    if (toDelete.isNotEmpty) {
      postUIDs.removeWhere((e) => toDelete.contains(e));
      localDataManager.writePostTrack(postUIDs);
    }
  }

  // * Notification related

  void _setupCloudOnMessage() {
    if (kIsWeb) {
      _setupWebNotificationClickListener();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _handleWebLaunchDeepLink();
      });
    }

    // when the app is opened (foreground messages)
    FirebaseMessaging.onMessage.listen((message) {
      debugPrint(
          '-----------------Hello from on message! Here is the message: ${message.data}');
      _handleOnMessage(message);
    });

    // when the app is opened in the background of device
    FirebaseMessaging.onMessageOpenedApp.listen((message) {
      debugPrint(
          '-----------------Hello from on message opened app! Here is the message: ${message.data}');
      _handleOnMessageOpenedBackground(message);
    });

    FirebaseMessaging.instance.getInitialMessage().then((message) {
      if (message != null) {
        _handleInitialMessage(message);
      }
    });
  }

  /// Web: open post/info when the service worker focuses an existing tab.
  void _setupWebNotificationClickListener() {
    if (!kIsWeb) return;

    void handleClickMessage(dynamic raw) {
      if (raw is! Map) return;
      if (raw['type'] != 'NOTIFICATION_CLICKED') return;

      final payload = raw['data'];
      if (payload is! Map) return;

      _openFromNotificationData(
          WebNotificationDeepLink.extractAppData(payload));
    }

    // Service worker client.postMessage is delivered on navigator.serviceWorker.
    html.window.navigator.serviceWorker?.onMessage.listen((event) {
      handleClickMessage(event.data);
    });
    html.window.onMessage.listen((event) {
      handleClickMessage(event.data);
    });
  }

  void _handleWebLaunchDeepLink() {
    final params = WebNotificationDeepLink.consumeLaunchParams();
    if (params.isEmpty) return;
    _openFromNotificationData(params);
  }

  Future<void> _openFromNotificationData(Map<String, dynamic> data) async {
    final appData = WebNotificationDeepLink.extractAppData(data);
    if (appData.containsKey('PostID')) {
      final postID = appData['PostID']?.toString() ?? '';
      if (postID.isEmpty) return;
      final head = await _reloadEventHead(postID);
      if (!mounted) return;
      AppLinks.openPost(context, id: postID, extra: head);
      if (head != null) _updateUserRoles();
      return;
    }

    if (appData.containsKey('InfoPage')) {
      final infoPage = appData['InfoPage']?.toString() ?? '';
      if (infoPage.isEmpty) return;
      if (!mounted) return;
      AppLinks.openInfo(context, id: infoPage);
      return;
    }

    if (appData.containsKey('SurveyID')) {
      final surveyId = appData['SurveyID']?.toString() ?? '';
      if (surveyId.isEmpty) return;
      if (!mounted) return;
      AppLinks.openPersonalSurvey(
        context,
        id: surveyId,
        review: WebNotificationDeepLink.wantsSurveyReview(appData),
      );
      return;
    }

    if (WebNotificationDeepLink.wantsDevotionalJournal(appData)) {
      if (!mounted) return;
      AppLinks.openDevotionalsJournal(context);
    }
  }

  Future<void> _handleInitialMessage(final RemoteMessage message) async {
    await _openFromNotificationData(message.data);
  }

  Future<void> _handleOnMessage(final RemoteMessage message) async {
    final appData = WebNotificationDeepLink.extractAppData(message.data);
    final bool openPage = _appContext.sharedPref.loggedOut
        ? false
        : await _showFCMMessage(message, appData);

    if (appData.containsKey('PostID')) {
      final String postID = appData['PostID'].toString();
      final head = await _reloadEventHead(postID);
      if (openPage && mounted) {
        AppLinks.openPost(context, id: postID, extra: head);
      }
      if (head != null) _updateUserRoles();
    } else if (appData.containsKey('InfoPage') && openPage) {
      AppLinks.openInfo(context, id: appData['InfoPage'].toString());
    } else if (appData.containsKey('SurveyID') && openPage) {
      final surveyId = appData['SurveyID']?.toString() ?? '';
      if (surveyId.isNotEmpty && mounted) {
        AppLinks.openPersonalSurvey(
          context,
          id: surveyId,
          review: WebNotificationDeepLink.wantsSurveyReview(appData),
        );
      }
    } else if (WebNotificationDeepLink.wantsDevotionalJournal(appData) &&
        openPage &&
        mounted) {
      AppLinks.openDevotionalsJournal(context);
    }
  }

  Future<void> _handleOnMessageOpenedBackground(
      final RemoteMessage message) async {
    await _openFromNotificationData(message.data);
  }

  Future<EventHead?> _reloadEventHead(final String postID) async {
    try {
      final head = await EventHeadDBManager().fetchHeadIfExists(postID);
      if (head != null) {
        _appContext.addOrUpdatePostHead(head);
      }
      return head;
    } catch (e) {
      debugPrint('Failed to reload post head $postID: $e');
      return null;
    }
  }

  // all notifications potentially will be asking to open a page
  // well... maybe not, let's make it an optional thing
  Future<bool> _showFCMMessage(
      final RemoteMessage message, Map<String, dynamic> appData) async {
    final RemoteNotification? notification = message.notification;
    if (notification == null) return false;

    final String? closeText = appData['CloseText']?.toString();
    final String? superImageUrl = appData['SuperImageUrl']?.toString();
    final l10n = AppLocalizations.of(context)!;
    final kind = WebNotificationDeepLink.openActionKind(appData);
    final String? openLabel = switch (kind) {
      WebNotificationDeepLink.openKindPost => l10n.notificationViewPost,
      WebNotificationDeepLink.openKindInfo => l10n.notificationViewPage,
      WebNotificationDeepLink.openKindSurvey => l10n.notificationViewSurvey,
      WebNotificationDeepLink.openKindDevotional =>
        l10n.notificationViewDevotional,
      _ => null,
    };

    String? imageUrl;
    if (kIsWeb) {
      imageUrl = superImageUrl ?? notification.web?.image;
    } else {
      imageUrl = superImageUrl ??
          (Platform.isAndroid
              ? notification.android?.imageUrl
              : notification.apple?.imageUrl);
    }

    bool result = false;
    final dismissLabel = closeText ?? l10n.notificationDismiss;

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AppDialog(
        icon: imageUrl == null ? Icons.notifications_outlined : null,
        title: notification.title,
        message: notification.body,
        maxWidth: ResponsiveLayout.reviewDialogMaxWidth,
        child: imageUrl == null
            ? null
            : ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.network(
                  NetworkImageHelper.getImageUrl(imageUrl),
                  fit: BoxFit.cover,
                ),
              ),
        actions: openLabel != null
            ? AppDialogActions(
                onCancel: () => Navigator.of(context).pop(),
                cancelLabel: dismissLabel,
                onConfirm: () {
                  result = true;
                  Navigator.of(context).pop();
                },
                confirmLabel: openLabel,
              )
            : AppDialogActions(
                onConfirm: () => Navigator.of(context).pop(),
                confirmLabel: dismissLabel,
              ),
      ),
    );

    return result;
  }

  // in the case that the notification is on a Post Update - receiving word of a role
  Future<void> _updateUserRoles() async {
    final UserDBManager userDBManager = UserDBManager();
    _appContext.setCurrentUserRoles(
        await userDBManager.fetchUserRoles(_appContext.currentUser.id));
  }

  void _refreshSurveyTodo() {
    if (_appContext.isCurrentUserGuest) {
      SurveyTodoCache.instance.clear();
      DevotionalSessionCache.clear();
      return;
    }
    final authId = AuthManager().currentAuthUIDOrNull ?? '';
    final userId = _appContext.currentUser.id;
    SurveyTodoCache.instance.refresh(authId: authId, userId: userId);
  }

  // * maintenance work

  /// Cache user profile images using Hive (works on all platforms including web)
  Future<void> _performUserImageCache() async {
    final LocalDataManager localDataManager = LocalDataManager();

    for (final user in _appContext.allUsers) {
      final bool hasImage = await localDataManager.hasUserImage(user.id);

      if (user.imgSrc.isNotEmpty && !hasImage) {
        // User has image URL but not cached - download and cache it
        debugPrint(
            'Caching user profile pic for ${user.forname} ID ${user.id}');
        try {
          final String imageUrl = NetworkImageHelper.getImageUrl(user.imgSrc);
          final response = await http.get(Uri.parse(imageUrl));
          if (response.statusCode == 200) {
            await localDataManager.writeUserImage(user.id, response.bodyBytes);
          }
        } catch (e) {
          debugPrint('Error caching image for ${user.forname}: $e');
        }
      } else if (user.imgSrc.isEmpty && hasImage) {
        // User removed image but it's still cached - delete it
        debugPrint(
            'Deleting cached profile pic for ${user.forname} ID ${user.id}');
        await localDataManager.deleteUserImage(user.id);
      }
    }
  }
}

/// Slides phone shell chrome off the bottom while a hub list scrolls down.
class _PhoneChromeSlide extends StatelessWidget {
  const _PhoneChromeSlide({
    required this.visible,
    required this.child,
  });

  final bool visible;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      ignoring: !visible,
      child: AnimatedSlide(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutCubic,
        offset: visible ? Offset.zero : const Offset(0, 1),
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 200),
          opacity: visible ? 1 : 0,
          child: child,
        ),
      ),
    );
  }
}

/// Phone shell tabs: Bulletin, CTRIM, Cell Groups, Devotionals, and Personal.
///
/// A floating pill leaves Donations off the row. Donations stays on About
/// and on the wide rail. The surround is transparent so the hub page shows
/// around the bar.
class _PhoneShellNav extends StatelessWidget {
  const _PhoneShellNav({
    required this.destinations,
    required this.selectedIndex,
    required this.personalLabel,
    required this.donationsIndex,
    required this.onDestinationSelected,
  });

  static const double barHeight = 64;
  static const double _topGap = 8;
  static const double _bottomGap = 12;

  final List<_NavDestination> destinations;
  final int selectedIndex;
  final String personalLabel;
  final int donationsIndex;
  final ValueChanged<int> onDestinationSelected;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Material(
      type: MaterialType.transparency,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, _topGap, 16, _bottomGap),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: colorScheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: colorScheme.outlineVariant),
            ),
            child: SizedBox(
              height: barHeight,
              child: Row(
                children: [
                  for (var index = 0; index < destinations.length; index++)
                    if (index != donationsIndex)
                      Expanded(
                        child: _PhoneShellNavItem(
                          icon: destinations[index].label == personalLabel
                              ? PersonalNavIcon(icon: destinations[index].icon)
                              : Icon(destinations[index].icon),
                          label: destinations[index].label,
                          selected: selectedIndex == index,
                          selectedColor: colorScheme.primary,
                          unselectedColor: colorScheme.onSurfaceVariant,
                          selectedFill: colorScheme.secondaryContainer,
                          onTap: () => onDestinationSelected(index),
                        ),
                      ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PhoneShellNavItem extends StatelessWidget {
  const _PhoneShellNavItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.selectedColor,
    required this.unselectedColor,
    required this.selectedFill,
    required this.onTap,
  });

  final Widget icon;
  final String label;
  final bool selected;
  final Color selectedColor;
  final Color unselectedColor;
  final Color selectedFill;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? selectedColor : unselectedColor;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
      child: Material(
        type: selected ? MaterialType.canvas : MaterialType.transparency,
        color: selected ? selectedFill : null,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Semantics(
            button: true,
            selected: selected,
            label: label,
            excludeSemantics: true,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconTheme(
                  data: IconThemeData(color: color, size: 22),
                  child: icon,
                ),
                const SizedBox(height: 2),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: color,
                    fontSize: 11,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NavSectionGroup {
  const _NavSectionGroup({
    required this.destinationIndex,
    required this.sections,
    required this.selectedSection,
    required this.onSectionSelected,
  });

  final int destinationIndex;
  final List<({String label, IconData icon})> sections;
  final int selectedSection;
  final ValueChanged<int> onSectionSelected;
}

class _ShellNavRail extends StatelessWidget {
  const _ShellNavRail({
    required this.destinations,
    required this.selectedIndex,
    required this.personalLabel,
    required this.donationsIndex,
    required this.nestSections,
    required this.groups,
    required this.onDestinationSelected,
    required this.width,
  });

  final List<_NavDestination> destinations;
  final int selectedIndex;
  final String personalLabel;
  final int donationsIndex;
  final bool nestSections;
  final List<_NavSectionGroup> groups;
  final ValueChanged<int> onDestinationSelected;
  final double width;

  _NavSectionGroup? _groupFor(int index) {
    for (final group in groups) {
      if (group.destinationIndex == index) return group;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context)!;
    final donations = destinations[donationsIndex];
    return Material(
      color: colorScheme.surface,
      child: SizedBox(
        width: width,
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.asset(
                    'assets/images/ctrim_logo.png',
                    width: 48,
                    height: 48,
                    errorBuilder: (_, __, ___) => Icon(
                      Icons.church,
                      size: 48,
                      color: colorScheme.primary,
                    ),
                  ),
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  children: [
                    for (var index = 0; index < destinations.length; index++)
                      if (index != donationsIndex)
                        ..._destination(context, index),
                  ],
                ),
              ),
              _DonationsRailCta(
                icon: donations.icon,
                label: l10n.donationsTitle,
                subtitle: l10n.donationsMenuSubtitle,
                selected: selectedIndex == donationsIndex,
                showLabel: nestSections,
                onTap: () => onDestinationSelected(donationsIndex),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _destination(BuildContext context, int index) {
    final dest = destinations[index];
    final selected = selectedIndex == index;
    final icon = dest.label == personalLabel
        ? PersonalNavIcon(icon: dest.icon)
        : Icon(dest.icon);
    final group = _groupFor(index);
    final showChildren = nestSections && group != null && selected;

    if (!nestSections && group != null) {
      return [
        PopupMenuButton<int>(
          tooltip: dest.label,
          offset: Offset(width - 8, 0),
          onOpened: () {
            if (!selected) onDestinationSelected(index);
          },
          onSelected: group.onSectionSelected,
          itemBuilder: (context) => [
            for (var section = 0; section < group.sections.length; section++)
              PopupMenuItem<int>(
                value: section,
                child: Row(
                  children: [
                    Icon(
                      group.sections[section].icon,
                      color: selected && group.selectedSection == section
                          ? Theme.of(context).colorScheme.primary
                          : null,
                    ),
                    const SizedBox(width: 12),
                    Text(
                      group.sections[section].label,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight:
                                selected && group.selectedSection == section
                                    ? FontWeight.w600
                                    : FontWeight.w500,
                          ),
                    ),
                  ],
                ),
              ),
          ],
          child: _RailButton(
            icon: icon,
            label: dest.label,
            selected: selected,
            showLabel: false,
            tooltip: dest.label,
          ),
        ),
      ];
    }

    final sectionButtons = group == null
        ? const <Widget>[]
        : [
            for (var section = 0; section < group.sections.length; section++)
              _RailButton(
                icon: Icon(group.sections[section].icon),
                label: group.sections[section].label,
                selected: group.selectedSection == section,
                showLabel: true,
                indented: true,
                onTap: () => group.onSectionSelected(section),
              ),
          ];

    return [
      Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _RailButton(
            icon: icon,
            label: dest.label,
            selected: selected,
            showLabel: nestSections,
            tooltip: nestSections ? '' : dest.label,
            onTap: () => onDestinationSelected(index),
          ),
          if (group != null)
            AnimatedSize(
              duration: const Duration(milliseconds: 280),
              curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              child: showChildren
                  ? Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: sectionButtons,
                    )
                  : const SizedBox(width: double.infinity),
            ),
        ],
      ),
    ];
  }
}

/// Pinned donations control at the foot of the wide shell rail.
///
/// Labeled desktop rails get a short title + subtitle panel; tablet icon rails
/// keep a compact bordered icon so it still reads apart from the main tabs.
class _DonationsRailCta extends StatelessWidget {
  const _DonationsRailCta({
    required this.icon,
    required this.label,
    required this.subtitle,
    required this.selected,
    required this.showLabel,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String subtitle;
  final bool selected;
  final bool showLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final gold = theme.extension<CtrimColors>()?.gold ?? CtrimPalette.gold;
    final borderColor =
        selected ? gold.withValues(alpha: 0.55) : colorScheme.outlineVariant;
    final fill = selected
        ? colorScheme.secondaryContainer
        : colorScheme.surfaceContainerLow.withValues(alpha: 0.85);
    final foreground = selected
        ? colorScheme.onSecondaryContainer
        : colorScheme.onSurfaceVariant;
    final iconColor = selected ? gold : foreground;

    final button = Material(
      color: fill,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: borderColor),
          ),
          child: showLabel
              ? Padding(
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: gold.withValues(alpha: selected ? 0.22 : 0.14),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(icon, color: iconColor, size: 22),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.titleSmall?.copyWith(
                                color: selected
                                    ? colorScheme.onSecondaryContainer
                                    : colorScheme.onSurface,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              subtitle,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: foreground,
                                height: 1.25,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                )
              : SizedBox(
                  height: 52,
                  child: Center(
                    child: Icon(icon, color: iconColor, size: 24),
                  ),
                ),
        ),
      ),
    );

    return Padding(
      padding: EdgeInsets.fromLTRB(
        showLabel ? 12 : 8,
        8,
        showLabel ? 12 : 8,
        12,
      ),
      child: showLabel ? button : Tooltip(message: label, child: button),
    );
  }
}

class _RailButton extends StatelessWidget {
  const _RailButton({
    required this.icon,
    required this.label,
    required this.selected,
    required this.showLabel,
    this.indented = false,
    this.tooltip = '',
    this.onTap,
  });

  final Widget icon;
  final String label;
  final bool selected;
  final bool showLabel;
  final bool indented;
  final String tooltip;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final foreground = selected
        ? colorScheme.onSecondaryContainer
        : colorScheme.onSurfaceVariant;
    final button = Padding(
      padding: EdgeInsets.only(left: indented ? 12 : 0, bottom: 4),
      child: Material(
        color: selected ? colorScheme.secondaryContainer : Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: showLabel ? 12 : 0,
              vertical: 10,
            ),
            child: showLabel
                ? Row(
                    children: [
                      IconTheme(
                        data: IconThemeData(color: foreground, size: 24),
                        child: icon,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style:
                              Theme.of(context).textTheme.titleMedium?.copyWith(
                                    color: foreground,
                                    fontWeight: selected
                                        ? FontWeight.w600
                                        : FontWeight.w500,
                                  ),
                        ),
                      ),
                    ],
                  )
                : Center(
                    child: IconTheme(
                      data: IconThemeData(color: foreground, size: 24),
                      child: icon,
                    ),
                  ),
          ),
        ),
      ),
    );
    if (tooltip.isEmpty) return button;
    return Tooltip(message: tooltip, child: button);
  }
}

class _AddPostFab extends StatelessWidget {
  const _AddPostFab();

  @override
  Widget build(BuildContext context) {
    final canManage = context.select(
      (AppContext c) => (c.sessionEpoch, c.currentUser.canManagePostTemplates),
    );
    if (!canManage.$2) return const SizedBox.shrink();

    final uid = context.read<AppContext>().currentUser.id;
    return FloatingActionButton.extended(
      icon: const Icon(Icons.post_add),
      onPressed: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => SelectPostTemplatePage(
              eventContext: EventContext.adding(currentUserID: uid),
            ),
          ),
        );
      },
      label: const Text('Add Post'),
    );
  }
}
