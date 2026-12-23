import 'dart:async';

import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'firebase/auth_manager.dart';
import 'firebase_options.dart';
import 'src/app.dart';
import 'src/settings/settings_controller.dart';
import 'src/settings/settings_service.dart';
import 'utility/app_analytics.dart';
import 'utility/app_context.dart';
import 'utility/cache/local_data_manager.dart';
import 'utility/startup_load.dart';
import 'widgets/startup_screen.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_web_plugins/url_strategy.dart';

SettingsController? _settingsController;
SharedPreferences? _preferences;
bool _bootstrapRunning = false;
bool _hiveReady = false;
bool _firebaseReady = false;
bool _appCheckReady = false;

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (kIsWeb) {
    usePathUrlStrategy();
  }

  // Shared preferences + theme settings before the first frame so the preferred
  // ThemeMode is ready (system / light / dark) without a flash.
  final SharedPreferences prefInstance = await SharedPreferences.getInstance();
  final settingsController = SettingsController(SettingsService(prefInstance));
  await settingsController.loadSettings();
  _preferences = prefInstance;
  _settingsController = settingsController;

  // Paint a holding cover before Hive, Firebase, and App Check. The shell and
  // router mount only after those services are ready.
  runApp(StartupHoldingApp(settingsController: settingsController));
  await _bootstrapServices();
}

Future<void> _bootstrapServices() async {
  if (_bootstrapRunning) return;
  _bootstrapRunning = true;
  final SettingsController settingsController = _settingsController!;
  final SharedPreferences prefInstance = _preferences!;
  try {
    if (!_hiveReady) {
      await LocalDataManager.initialize();
      _hiveReady = true;
    }

    if (!_firebaseReady) {
      if (Firebase.apps.isEmpty) {
        if (kIsWeb) {
          await Firebase.initializeApp(options: DefaultFirebaseOptions.web);
        } else {
          await Firebase.initializeApp(
              options: DefaultFirebaseOptions.currentPlatform);
        }
      }
      _firebaseReady = true;
    }

    if (!_appCheckReady) {
      await _activateAppCheck();
      _appCheckReady = true;
    }

    // * Make sure we connect to the emulator on debug
    // if (kDebugMode) {
    //   try {
    //     await FirebaseAuth.instance.useAuthEmulator('localhost', 9099);
    //     FirebaseFirestore.instance.useFirestoreEmulator('localhost', 8080);
    //   } on Exception catch (e) {
    //     debugPrint(e.toString());
    //   }
    // }

    final AuthManager authManager = AuthManager();
    final FirebaseAnalytics firebaseAnalytics = FirebaseAnalytics.instance;
    await firebaseAnalytics.setAnalyticsCollectionEnabled(kReleaseMode);
    final AppAnalytics analytics = AppAnalytics(
      FirebaseAnalyticsClient(firebaseAnalytics),
    );

    String? cacheDir, appDir;
    try {
      cacheDir = await getTemporaryDirectory().then((dir) => dir.path);
      appDir = await getApplicationDocumentsDirectory().then((dir) => dir.path);
    } on Exception catch (e) {
      debugPrint('-------- error getting directories: $e');
    }

    // * Always start as guest, then silently upgrade if credentials exist
    final String? email = prefInstance.getString('email'),
        pass = prefInstance.getString('password');

    final AppContext guestContext = AppContext(
        prefInstance: prefInstance,
        cacheDir: cacheDir,
        appDir: appDir,
        analytics: analytics);

    runApp(MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: guestContext),
        ChangeNotifierProvider.value(value: settingsController),
      ],
      child: MyApp(
        settingsController: settingsController,
        preferredHomeTab: () => guestContext.sharedPref.preferredStartupTab,
        loadStartup: (onProgress) async {
          // App Check on web debug needs a moment before the first Firestore read.
          if (kIsWeb && kDebugMode) {
            await Future.delayed(const Duration(milliseconds: 500));
            debugPrint('✅ App Check should be ready, starting data fetch...');
          }
          await loadEssentialAppData(
            app: guestContext,
            preferences: prefInstance,
            authManager: authManager,
            email: email,
            password: pass,
            onProgress: onProgress,
            landingPath: Uri.base.path,
            preferredStartupTab: guestContext.sharedPref.preferredStartupTab,
          );
        },
      ),
    ));
  } catch (e, st) {
    debugPrint('Startup bootstrap failed: $e');
    runApp(StartupHoldingApp(
      settingsController: settingsController,
      error: e,
      errorStackTrace: st,
      onRetry: () {
        runApp(StartupHoldingApp(settingsController: settingsController));
        unawaited(_bootstrapServices());
      },
    ));
  } finally {
    _bootstrapRunning = false;
  }
}

/// Initialize Firebase App Check for DDoS/abuse protection.
Future<void> _activateAppCheck() async {
  if (kDebugMode && kIsWeb) {
    // For web debug mode, we need to set the debug token
    // The debug token will be printed in the browser console on first run
    debugPrint(
        '🔧 Running in DEBUG mode - Firebase App Check will generate a debug token');
    debugPrint(
        '📋 Check your browser console for: "Firebase App Check debug token:"');
    debugPrint(
        '🔗 Add the token at: https://console.firebase.google.com/project/_/appcheck/apps');

    await FirebaseAppCheck.instance.activate(
      providerWeb:
          ReCaptchaV3Provider('6Lezkk8sAAAAAHFUtJ6XpEviEaxFleXpMhZhHFfh'),
    );

    // Enable auto token refresh
    await FirebaseAppCheck.instance.setTokenAutoRefreshEnabled(true);
  } else {
    // Production mode - use reCAPTCHA verification
    await FirebaseAppCheck.instance.activate(
      providerWeb:
          ReCaptchaV3Provider('6Lezkk8sAAAAAHFUtJ6XpEviEaxFleXpMhZhHFfh'),
    );
  }
}
