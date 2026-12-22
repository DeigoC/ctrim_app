import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:go_router/go_router.dart';

import '../utility/cache/local_data_manager.dart';
import '../utility/responsive_layout.dart';
import '../utility/startup_load.dart';
import '../widgets/startup_screen.dart';
import 'app_router.dart';
import 'localization/app_localizations.dart';
import 'settings/settings_controller.dart';
import 'theme/app_theme.dart';

class MyApp extends StatefulWidget {
  const MyApp({
    super.key,
    required this.settingsController,
    required this.loadStartup,
    required this.preferredHomeTab,
  });

  final SettingsController settingsController;
  final Future<void> Function(StartupProgressReporter onProgress) loadStartup;
  final int Function() preferredHomeTab;

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> with WidgetsBindingObserver {
  late final GoRouter _router = createAppRouter(
    preferredHomeTab: widget.preferredHomeTab,
  );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_recoverHiveAfterForeground());
    }
  }

  Future<void> _recoverHiveAfterForeground() async {
    try {
      await LocalDataManager.recoverAfterForeground();
    } catch (e) {
      debugPrint('Hive recover after foreground failed: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.settingsController,
      builder: (BuildContext context, Widget? child) {
        return MaterialApp.router(
          title: 'CTRIM',
          restorationScopeId: 'app',
          routerConfig: _router,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
            FlutterQuillLocalizations.delegate,
          ],
          supportedLocales: const [
            Locale('en', ''),
          ],
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: widget.settingsController.themeMode,
          builder: (context, child) {
            final theme = Theme.of(context);
            final l10n = AppLocalizations.of(context)!;
            return Theme(
              data: theme.copyWith(
                bottomSheetTheme: theme.bottomSheetTheme.copyWith(
                  constraints:
                      ResponsiveLayout.bottomSheetConstraintsOf(context),
                ),
              ),
              child: StartupGate(
                title: l10n.startupTitle,
                messageFor: (step) => _startupStepMessage(l10n, step),
                loadStartup: widget.loadStartup,
                child: child ?? const SizedBox.shrink(),
              ),
            );
          },
        );
      },
    );
  }
}

String _startupStepMessage(AppLocalizations l10n, StartupLoadStep step) {
  switch (step) {
    case StartupLoadStep.opening:
      return l10n.startupOpening;
    case StartupLoadStep.catalogs:
      return l10n.startupCatalogs;
    case StartupLoadStep.posts:
      return l10n.startupPosts;
    case StartupLoadStep.people:
      return l10n.startupPeople;
    case StartupLoadStep.signingIn:
      return l10n.startupSigningIn;
  }
}
