import 'dart:io' show Platform;

import 'package:firebase_auth/firebase_auth.dart' as auth;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../firebase/auth_manager.dart';
import '../firebase/db_managers/everyone_db_manager.dart';
import '../firebase/db_managers/user_db_manager.dart';
import '../firebase/messaging_manager.dart';
import '../utility/app_context.dart';
import '../utility/app_links.dart';
import '../utility/dialog_manager.dart';
import '../src/localization/app_localizations.dart';
import '../utility/event_heads_repository.dart';
import '../utility/placeholder_user_permissions.dart';
import '../utility/users_directory.dart';
import '../utility/responsive_layout.dart';
import '../utility/users_repository.dart';
import '../utility/notifications/web_notification_lifecycle.dart';
import 'home_page.dart';
import 'welcome_hero_header.dart';
import 'welcome_login_tab.dart';
import 'welcome_register_tab.dart';
import 'welcome_waiting_verification.dart';

class WelcomePage extends StatefulWidget {
  const WelcomePage({super.key});

  @override
  State<WelcomePage> createState() => _WelcomePageState();
}

class _WelcomePageState extends State<WelcomePage>
    with TickerProviderStateMixin {
  late final TabController _tabController;
  late final AppContext _appContext;
  late final AnimationController _heroAnimationController;
  late final AnimationController _contentAnimationController;
  late final Animation<double> _heroFadeAnimation;
  late final Animation<double> _heroScaleAnimation;
  late final Animation<double> _contentFadeAnimation;
  late final Animation<Offset> _contentSlideAnimation;

  // Form controllers
  final TextEditingController _tecRegistrationEmail = TextEditingController();
  final TextEditingController _tecRegistrationPassword =
      TextEditingController();
  final TextEditingController _tecRegistrationPasswordConfirmation =
      TextEditingController();
  final TextEditingController _tecLoginEmail = TextEditingController();
  final TextEditingController _tecLoginPassword = TextEditingController();

  // Form keys for validation
  final GlobalKey<FormState> _loginFormKey = GlobalKey<FormState>();
  final GlobalKey<FormState> _registrationFormKey = GlobalKey<FormState>();

  // Managers
  final AuthManager _authManager = AuthManager();
  final EveryoneDBManager _everyoneDBManager = EveryoneDBManager();
  final UserDBManager _userDBManager = UserDBManager();

  // Focus nodes
  final FocusNode _fnRegisterPassword = FocusNode();
  final FocusNode _fnConfirmPassword = FocusNode();
  final FocusNode _fnLoginPassword = FocusNode();

  // State variables
  bool _isWaitingForVerification = false;
  bool _showLoginPassword = false;
  bool _showRegisterPassword = false;
  bool _showConfirmPassword = false;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _appContext = Provider.of<AppContext>(context, listen: false);

    // Snappy functional motion — easeOutCubic family (no elastic bounce).
    _heroAnimationController = AnimationController(
      duration: const Duration(milliseconds: 560),
      vsync: this,
    );

    _contentAnimationController = AnimationController(
      duration: const Duration(milliseconds: 420),
      vsync: this,
    );

    _heroFadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _heroAnimationController,
      curve: Curves.easeOutCubic,
    ));

    _heroScaleAnimation = Tween<double>(
      begin: 0.96,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _heroAnimationController,
      curve: Curves.easeOutCubic,
    ));

    _contentFadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _contentAnimationController,
      curve: Curves.easeOutCubic,
    ));

    _contentSlideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.04),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _contentAnimationController,
      curve: Curves.easeOutCubic,
    ));

    _startAnimations();
  }

  void _startAnimations() {
    Future.delayed(const Duration(milliseconds: 80), () {
      if (mounted) {
        _heroAnimationController.forward();
      }
    });

    Future.delayed(const Duration(milliseconds: 180), () {
      if (mounted) {
        _contentAnimationController.forward();
      }
    });
  }

  @override
  void dispose() {
    _tecRegistrationEmail.dispose();
    _tecRegistrationPassword.dispose();
    _tecRegistrationPasswordConfirmation.dispose();
    _fnRegisterPassword.dispose();
    _fnConfirmPassword.dispose();
    _tecLoginEmail.dispose();
    _tecLoginPassword.dispose();
    _fnLoginPassword.dispose();
    _heroAnimationController.dispose();
    _contentAnimationController.dispose();
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isWide = ResponsiveLayout.isWideScreenOf(context);

    return Scaffold(
      backgroundColor: colorScheme.surface,
      body: _isWaitingForVerification
          ? SafeArea(
              child: WelcomeWaitingVerification(
                theme: theme,
                colorScheme: colorScheme,
                email: _tecRegistrationEmail.text.trim(),
                isLoading: _isLoading,
                onRefresh: _onRefreshVerificationClick,
              ),
            )
          : isWide
              ? _buildWideContent(theme, colorScheme)
              : SafeArea(
                  child: _buildCompactContent(theme, colorScheme),
                ),
    );
  }

  Widget _buildWideContent(ThemeData theme, ColorScheme colorScheme) {
    return Row(
      children: [
        Expanded(
          flex: 5,
          child: WelcomeHeroHeader(
            theme: theme,
            colorScheme: colorScheme,
            fadeAnimation: _heroFadeAnimation,
            scaleAnimation: _heroScaleAnimation,
            atmosphere: true,
          ),
        ),
        Expanded(
          flex: 4,
          child: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: ResponsiveLayout.loginMaxWidth,
                ),
                child: _buildAuthColumn(
                  theme: theme,
                  colorScheme: colorScheme,
                  horizontalPadding: 32,
                  includeCompactHero: false,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCompactContent(ThemeData theme, ColorScheme colorScheme) {
    final size = MediaQuery.of(context).size;
    final horizontalPadding = ResponsiveLayout.horizontalGutter(
      size.width,
      style: GutterStyle.medium,
      narrowPadding: 24.0,
    );

    return NestedScrollView(
      headerSliverBuilder: (BuildContext context, bool innerBoxIsScrolled) {
        return [
          SliverToBoxAdapter(
            child: WelcomeHeroHeader(
              theme: theme,
              colorScheme: colorScheme,
              fadeAnimation: _heroFadeAnimation,
              scaleAnimation: _heroScaleAnimation,
            ),
          ),
          SliverPersistentHeader(
            pinned: true,
            delegate: StickyTabBarDelegate(
              child: AnimatedBuilder(
                animation: _contentFadeAnimation,
                builder: (context, child) {
                  return Opacity(
                    opacity: _contentFadeAnimation.value,
                    child: ColoredBox(
                      color: colorScheme.surface,
                      child: Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: horizontalPadding,
                          vertical: 8,
                        ),
                        child: _buildTabBar(theme, colorScheme),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ];
      },
      body: _buildAnimatedTabViews(
        theme: theme,
        colorScheme: colorScheme,
        horizontalPadding: horizontalPadding,
      ),
    );
  }

  Widget _buildAuthColumn({
    required ThemeData theme,
    required ColorScheme colorScheme,
    required double horizontalPadding,
    required bool includeCompactHero,
  }) {
    return Column(
      children: [
        if (includeCompactHero)
          WelcomeHeroHeader(
            theme: theme,
            colorScheme: colorScheme,
            fadeAnimation: _heroFadeAnimation,
            scaleAnimation: _heroScaleAnimation,
          ),
        Padding(
          padding: EdgeInsets.fromLTRB(
            horizontalPadding,
            includeCompactHero ? 0 : 28,
            horizontalPadding,
            8,
          ),
          child: AnimatedBuilder(
            animation: _contentFadeAnimation,
            builder: (context, child) {
              return Opacity(
                opacity: _contentFadeAnimation.value,
                child: child,
              );
            },
            child: _buildTabBar(theme, colorScheme),
          ),
        ),
        Expanded(
          child: _buildAnimatedTabViews(
            theme: theme,
            colorScheme: colorScheme,
            horizontalPadding: horizontalPadding,
          ),
        ),
      ],
    );
  }

  Widget _buildTabBar(ThemeData theme, ColorScheme colorScheme) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLow.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colorScheme.outlineVariant),
      ),
      child: TabBar(
        controller: _tabController,
        indicator: BoxDecoration(
          color: colorScheme.primary,
          borderRadius: BorderRadius.circular(14),
        ),
        indicatorSize: TabBarIndicatorSize.tab,
        dividerColor: Colors.transparent,
        labelColor: colorScheme.onPrimary,
        unselectedLabelColor: colorScheme.onSurfaceVariant,
        labelStyle: theme.textTheme.titleMedium?.copyWith(
          fontWeight: FontWeight.w600,
        ),
        unselectedLabelStyle: theme.textTheme.titleMedium,
        labelPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        tabs: const [
          Tab(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Text('Sign Up'),
            ),
          ),
          Tab(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Text('Sign In'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAnimatedTabViews({
    required ThemeData theme,
    required ColorScheme colorScheme,
    required double horizontalPadding,
  }) {
    return AnimatedBuilder(
      animation: _contentSlideAnimation,
      builder: (context, child) {
        return SlideTransition(
          position: _contentSlideAnimation,
          child: FadeTransition(
            opacity: _contentFadeAnimation,
            child: child,
          ),
        );
      },
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
        child: TabBarView(
          controller: _tabController,
          children: [
            WelcomeRegisterTab(
              theme: theme,
              colorScheme: colorScheme,
              formKey: _registrationFormKey,
              emailController: _tecRegistrationEmail,
              passwordController: _tecRegistrationPassword,
              confirmPasswordController: _tecRegistrationPasswordConfirmation,
              passwordFocusNode: _fnRegisterPassword,
              confirmPasswordFocusNode: _fnConfirmPassword,
              showPassword: _showRegisterPassword,
              showConfirmPassword: _showConfirmPassword,
              isLoading: _isLoading,
              onTogglePassword: () {
                setState(() {
                  _showRegisterPassword = !_showRegisterPassword;
                });
              },
              onToggleConfirmPassword: () {
                setState(() {
                  _showConfirmPassword = !_showConfirmPassword;
                });
              },
              onRegister: _registerClick,
            ),
            WelcomeLoginTab(
              theme: theme,
              colorScheme: colorScheme,
              formKey: _loginFormKey,
              emailController: _tecLoginEmail,
              passwordController: _tecLoginPassword,
              passwordFocusNode: _fnLoginPassword,
              showPassword: _showLoginPassword,
              isLoading: _isLoading,
              onTogglePassword: () {
                setState(() {
                  _showLoginPassword = !_showLoginPassword;
                });
              },
              onLogin: _loginClick,
              onForgotEmail: _onForgotEmailClick,
            ),
          ],
        ),
      ),
    );
  }

  // * LOGIC
  Future<void> _loginClick() async {
    if (!_loginFormKey.currentState!.validate()) {
      return;
    }

    HapticFeedback.lightImpact();
    setState(() {
      _isLoading = true;
    });

    final loggedIn = await _attemptToLogin();
    if (!mounted) return;
    if (loggedIn) {
      _appContext.analytics.logLogin(loginMethod: 'welcome page');
      await _attemptToFetchAndSetUser();
      if (!mounted) return;
      await _instantiateTheRest(false);
    } else {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<bool> _attemptToLogin() async {
    return DialogManager.runWithProgressDialog(
      context: context,
      title: 'Signing In',
      subtitle: 'Please wait while we authenticate you...',
      errorTitle: 'Login Error',
      action: () async {
        try {
          await _authManager.loginAndReturnAuthID(
            _tecLoginEmail.text.trim(),
            _tecLoginPassword.text,
          );
        } on auth.FirebaseAuthException catch (e) {
          throw Exception(_firebaseAuthMessage(e));
        }

        if (!await _authManager.hasUserVerifiedEmail()) {
          await _authManager.signOut();
          throw Exception(
            'Please verify your email address before signing in. Check your inbox for the verification link.',
          );
        }
      },
    );
  }

  Future<void> _attemptToFetchAndSetUser() async {
    final u =
        await _userDBManager.fetchUserByAuthID(_authManager.currentAuthUID);
    if (u == null) {
      await _authManager.signOut();
      throw Exception(
        'No user profile found for this account. Please contact an admin.',
      );
    }
    if (!canSignInWithVolunteerProfile(u)) {
      await _authManager.signOut();
      throw Exception(
        AppLocalizations.of(context)!.volunteersLoginInactive,
      );
    }
    _appContext.setCurrentUser(u);
  }

  void _onForgotEmailClick() {
    if (_tecLoginEmail.text.trim().isEmpty) {
      DialogManager.showAlertDialog(
        context: context,
        title: 'Email Required',
        content: "Please enter your email address first, then try again.",
        icon: Icons.info_outline,
      );
      return;
    }

    DialogManager.showConfirmationDialog(
      context: context,
      title: 'Reset Password',
      content: "Send password reset link to '${_tecLoginEmail.text.trim()}'?",
      icon: Icons.email_outlined,
      confirmText: 'Send Link',
    ).then((confirm) async {
      if (!confirm || !mounted) return;
      final sent = await DialogManager.runWithProgressDialog(
        context: context,
        title: 'Sending Reset Link',
        subtitle: 'Sending email…',
        errorTitle: 'Could not send reset link',
        action: () async {
          try {
            await _authManager
                .sendPasswordResetEmail(_tecLoginEmail.text.trim());
          } on auth.FirebaseAuthException catch (e) {
            throw Exception(_firebaseAuthMessage(e));
          }
        },
      );
      if (!sent || !mounted) return;
      DialogManager.showSnackBar(
        context: context,
        message: 'Password reset link sent to ${_tecLoginEmail.text.trim()}',
        actionLabel: 'Got it',
        onActionPressed: () {
          ScaffoldMessenger.of(context).hideCurrentSnackBar();
        },
      );
    });
  }

  Future<void> _registerClick() async {
    if (!_registrationFormKey.currentState!.validate()) {
      return;
    }

    HapticFeedback.lightImpact();

    final bool confirmation = await DialogManager.showConfirmationDialog(
      context: context,
      title: 'Confirm Email Address',
      content:
          'We\'ll send a verification link to:\n\n${_tecRegistrationEmail.text.trim()}\n\nMake sure you can access this email address.',
      confirmText: 'Send Verification',
      icon: Icons.email_outlined,
    );

    if (confirmation) {
      setState(() {
        _isLoading = true;
      });

      final canVerifyEmail = await _attemptToRegister();
      if (!mounted) return;
      if (canVerifyEmail) {
        _appContext.analytics.logRegisterEmail();
        setState(() {
          _isWaitingForVerification = true;
          _isLoading = false;
        });
      } else {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<bool> _attemptToRegister() async {
    return DialogManager.runWithProgressDialog(
      context: context,
      title: 'Creating Account',
      subtitle: 'Setting up your account...',
      errorTitle: 'Registration Error',
      action: () async {
        try {
          await _authManager.registerUserAndSendVerification(
            _tecRegistrationEmail.text.trim(),
            _tecRegistrationPassword.text,
          );
        } on auth.FirebaseAuthException catch (e) {
          throw Exception(_firebaseAuthMessage(e));
        }
      },
    );
  }

  String _firebaseAuthMessage(auth.FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-email':
        return 'The email address is badly formatted. Please enter a valid email address.';
      case 'email-already-in-use':
        return 'This email is already registered. Please try signing in instead.';
      case 'weak-password':
        return 'The password is too weak. Please choose a stronger password with at least 6 characters.';
      case 'user-disabled':
        return 'This account has been disabled. Please contact support for assistance.';
      case 'user-not-found':
        return 'No account found with this email address. Please check your email or create a new account.';
      case 'wrong-password':
        return 'The password is incorrect. Please try again or reset your password if you\'ve forgotten it.';
      case 'too-many-requests':
        return 'Too many failed attempts. Please wait a moment before trying again.';
      case 'network-request-failed':
        return 'Unable to connect to the server. Please check your internet connection and try again.';
      default:
        return e.message?.isNotEmpty == true
            ? e.message!
            : 'An unexpected error occurred. Please try again later.';
    }
  }

  Future<void> _onRefreshVerificationClick() async {
    setState(() {
      _isLoading = true;
    });

    var verified = false;
    final checked = await DialogManager.runWithProgressDialog(
      context: context,
      title: 'Checking Verification',
      subtitle: 'Checking your email verification…',
      errorTitle: 'Verification check failed',
      action: () async {
        verified = await _authManager.hasUserVerifiedEmail();
      },
    );

    if (!mounted) return;
    if (!checked) {
      setState(() {
        _isLoading = false;
      });
      return;
    }

    if (!verified) {
      DialogManager.showAlertDialog(
        context: context,
        title: 'Email Not Verified',
        content:
            'Email verification is not complete yet. Please check your inbox at ${_tecRegistrationEmail.text} and click the verification link.',
        icon: Icons.mark_email_unread_outlined,
        isError: true,
      );
      setState(() {
        _isLoading = false;
      });
      return;
    }

    _appContext.analytics.logSignUp(signUpMethod: 'email-verified');
    debugPrint('creating user with auth: ${_authManager.currentAuthUID}');
    await _instantiateTheRest(true);
  }

  Future<void> _instantiateTheRest(bool fromRegistration) async {
    final ready = await DialogManager.runWithSteppedProgressDialog(
      title: 'Welcome to CTRIM!',
      initialMessage: 'Saving credentials…',
      context: context,
      errorTitle: 'Could not complete setup',
      action: (onProgress) async {
        const total = 4;
        onProgress(completed: 0, total: total, message: 'Saving credentials…');
        _saveCreds(fromRegistration);

        if (fromRegistration) {
          onProgress(
              completed: 1, total: total, message: 'Creating your profile…');
          await _everyoneDBManager.createUser(
              _authManager.currentAuthUID, _tecRegistrationEmail.text.trim());
        } else {
          onProgress(
              completed: 1, total: total, message: 'Setting up notifications…');
        }

        onProgress(
            completed: 2, total: total, message: 'Setting up notifications…');
        _saveFCMToken();

        onProgress(
            completed: 3, total: total, message: 'Loading posts and people…');
        await _fetchEssentialData();
        _appContext.sharedPref.setLoggedOut(false);
      },
    );

    if (!mounted || !ready) return;
    debugPrint('opened home page here');
    final navigator = Navigator.of(context);
    final router = GoRouter.of(context);
    final tabIndex = AppLinks.clampHomeTab(
      _appContext.sharedPref.preferredStartupTab,
    );
    navigator.pop();
    router.go(AppLinks.homeTabPath(tabIndex));
    navigator.push(
      MaterialPageRoute(builder: (_) => HomePage(tabIndex: tabIndex)),
    );
  }

  Future<void> _fetchEssentialData() async {
    final allUsers = await UsersRepository().fetchUsers();
    final heads = await EventHeadsRepository().fetchEventHeads();
    final current = _appContext.currentUser;
    _appContext.setAllUsers(
      current.id == '0'
          ? allUsers
          : directoryIncludingUser(users: allUsers, current: current),
    );
    _appContext.setAllEventHeads(heads);
  }

  Future<void> _saveFCMToken() async {
    final authID = _authManager.currentAuthUID;
    // Defer token registration on first open; HomePage shows welcome before any prompt.
    if (_appContext.sharedPref.isFirstOpen) return;

    if (kIsWeb) {
      await WebNotificationLifecycle().register(
        authId: authID,
        onTokenSaved: _appContext.sharedPref.saveFCMToken,
        prefs: _appContext.sharedPref,
        webAuthId: authID,
      );
      return;
    }

    final MessagingManager messagingManager = MessagingManager();
    final token = await messagingManager.getToken();
    if (token != null) {
      debugPrint('token to save is $token');
      _appContext.sharedPref.saveFCMToken(token);
      _everyoneDBManager.addTokenForAuthID(
          authID: authID, token: token, platform: Platform.operatingSystem);
    }
  }

  Future<void> _saveCreds(bool fromRegistration) async {
    if (fromRegistration) {
      debugPrint(
          'Creds to save are: ${_tecRegistrationEmail.text.trim()} with password ${_tecRegistrationPassword.text}');
      _appContext.sharedPref.saveCreds(
          _tecRegistrationEmail.text.trim(), _tecRegistrationPassword.text);
    } else {
      debugPrint(
          'Creds to save are: ${_tecLoginEmail.text.trim()} with password ${_tecLoginPassword.text}');
      _appContext.sharedPref
          .saveCreds(_tecLoginEmail.text.trim(), _tecLoginPassword.text);
    }
  }
}
