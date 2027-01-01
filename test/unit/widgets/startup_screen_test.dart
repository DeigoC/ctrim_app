import 'dart:async';

import 'package:ctrim_app/src/localization/app_localizations.dart';
import 'package:ctrim_app/src/settings/settings_controller.dart';
import 'package:ctrim_app/src/settings/settings_service.dart';
import 'package:ctrim_app/utility/startup_load.dart';
import 'package:ctrim_app/utility/startup_snippets.dart';
import 'package:ctrim_app/widgets/startup_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _firstSnippet = 'The Lord is my shepherd; I shall not want.';
const _secondSnippet =
    'Thou hast made us for thyself, O Lord, and our heart is restless until it rests in thee.';

Widget _localizedApp({
  required Widget home,
  bool disableAnimations = false,
}) {
  return MaterialApp(
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    builder: disableAnimations
        ? (context, child) {
            return MediaQuery(
              data: MediaQuery.of(context).copyWith(disableAnimations: true),
              child: child!,
            );
          }
        : null,
    home: home,
  );
}

StartupGate _heldGate(Completer<void> release) {
  return StartupGate(
    title: 'CTRIM',
    messageFor: (_) => 'Opening CTRIM…',
    loadStartup: (onProgress) => release.future,
    child: const Text('Bulletin'),
  );
}

void main() {
  testWidgets('holding cover prepares the app without fetch labels',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();
    final settingsController = SettingsController(SettingsService(preferences));
    await settingsController.loadSettings();

    await tester.pumpWidget(
      StartupHoldingApp(settingsController: settingsController),
    );
    await tester.pump();

    expect(find.text('CTRIM'), findsOneWidget);
    expect(find.text('Getting the app ready…'), findsOneWidget);
    expect(find.text('Loading people…'), findsNothing);
    expect(find.text('Loading the bulletin…'), findsNothing);
    expect(find.text('Opening CTRIM…'), findsNothing);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    expect(
      tester
          .widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator))
          .value,
      isNull,
    );
    expect(find.text(_firstSnippet), findsNothing);
  });

  testWidgets('holding cover stays on a bootstrap error', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();
    final settingsController = SettingsController(SettingsService(preferences));
    await settingsController.loadSettings();

    await tester.pumpWidget(
      StartupHoldingApp(
        settingsController: settingsController,
        error: StateError('bootstrap failed'),
        onRetry: () {},
      ),
    );
    await tester.pump();

    expect(find.text('CTRIM'), findsOneWidget);
    expect(find.text('Getting the app ready…'), findsNothing);
    expect(find.text('Copy error details'), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);
    expect(find.text('Loading people…'), findsNothing);

    await tester.pump(const Duration(seconds: 3));
    expect(find.text(_firstSnippet), findsNothing);
    expect(find.text('Copy error details'), findsOneWidget);
  });

  testWidgets('covers the shell with a stepped bar, then reveals it',
      (tester) async {
    final release = Completer<void>();
    final reports = <StartupLoadStep>[];

    await tester.pumpWidget(
      _localizedApp(
        home: StartupGate(
          title: 'CTRIM',
          messageFor: (step) {
            switch (step) {
              case StartupLoadStep.opening:
                return 'Opening CTRIM…';
              case StartupLoadStep.posts:
                return 'Loading the bulletin…';
              case StartupLoadStep.catalogs:
                return 'Loading churches and groups…';
              case StartupLoadStep.people:
                return 'Loading people…';
              case StartupLoadStep.signingIn:
                return 'Signing in…';
            }
          },
          loadStartup: (onProgress) async {
            onProgress(
              completed: 1,
              total: 3,
              step: StartupLoadStep.posts,
            );
            reports.add(StartupLoadStep.posts);
            await release.future;
          },
          child: const Text('Bulletin'),
        ),
      ),
    );

    expect(find.text('CTRIM'), findsOneWidget);
    expect(find.text('Opening CTRIM…'), findsOneWidget);
    expect(find.text(_firstSnippet), findsNothing);
    expect(find.text('Bulletin'), findsOneWidget);

    await tester.pump();
    expect(find.text('Loading the bulletin…'), findsOneWidget);
    expect(find.text('1 of 3'), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    expect(reports, [StartupLoadStep.posts]);

    expect(
      tester
          .widgetList<IgnorePointer>(
            find.ancestor(
              of: find.text('Bulletin'),
              matching: find.byType(IgnorePointer),
            ),
          )
          .any((pointer) => pointer.ignoring),
      isTrue,
    );

    release.complete();
    await tester.pump();
    expect(find.text('CTRIM'), findsOneWidget);
    expect(find.text('Bulletin'), findsOneWidget);
    expect(
      tester
          .widgetList<IgnorePointer>(
            find.ancestor(
              of: find.text('Bulletin'),
              matching: find.byType(IgnorePointer),
            ),
          )
          .any((pointer) => pointer.ignoring),
      isTrue,
    );

    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pump();

    expect(find.text('CTRIM'), findsNothing);
    expect(find.text('Bulletin'), findsOneWidget);
    expect(find.text(_firstSnippet), findsNothing);
    expect(
      tester
          .widgetList<IgnorePointer>(
            find.ancestor(
              of: find.text('Bulletin'),
              matching: find.byType(IgnorePointer),
            ),
          )
          .any((pointer) => pointer.ignoring),
      isFalse,
    );
  });

  testWidgets('reduced motion reveals the shell without a cover fade',
      (tester) async {
    final release = Completer<void>();

    await tester.pumpWidget(
      _localizedApp(
        disableAnimations: true,
        home: _heldGate(release),
      ),
    );

    await tester.pump();
    expect(find.text('CTRIM'), findsOneWidget);

    release.complete();
    await tester.pump();
    await tester.pump();

    expect(find.text('CTRIM'), findsNothing);
    expect(find.text('Bulletin'), findsOneWidget);
  });

  testWidgets('still reveals the shell when startup throws', (tester) async {
    await tester.pumpWidget(
      _localizedApp(
        home: StartupGate(
          title: 'CTRIM',
          messageFor: (_) => 'Opening CTRIM…',
          loadStartup: (onProgress) async {
            throw StateError('startup failed');
          },
          child: const Text('Bulletin'),
        ),
      ),
    );

    await tester.pump();
    expect(find.text('CTRIM'), findsOneWidget);

    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pump();

    expect(find.text('CTRIM'), findsNothing);
    expect(find.text('Bulletin'), findsOneWidget);
  });

  testWidgets('holding cover shows no snippet before 2 s', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();
    final settingsController = SettingsController(SettingsService(preferences));
    await settingsController.loadSettings();

    await tester.pumpWidget(
      StartupHoldingApp(settingsController: settingsController),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1999));

    expect(find.text('Getting the app ready…'), findsOneWidget);
    expect(find.text(_firstSnippet), findsNothing);
  });

  testWidgets('held cover fades in the first snippet after 2 s',
      (tester) async {
    final release = Completer<void>();

    await tester.pumpWidget(_localizedApp(home: _heldGate(release)));
    await tester.pump();

    expect(find.text('Opening CTRIM…'), findsOneWidget);
    expect(find.text(_firstSnippet), findsNothing);

    await tester.pump(StartupSnippets.appearAfter);
    expect(find.text(_firstSnippet), findsOneWidget);
    expect(find.text('Psalm 23:1'), findsOneWidget);
    expect(find.text('Opening CTRIM…'), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text(_firstSnippet), findsOneWidget);

    release.complete();
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pump();

    expect(find.text(_firstSnippet), findsNothing);
    expect(find.text('CTRIM'), findsNothing);
    expect(find.text('Bulletin'), findsOneWidget);
  });

  testWidgets('held cover rotates to the next snippet after 5 s',
      (tester) async {
    final release = Completer<void>();

    await tester.pumpWidget(_localizedApp(home: _heldGate(release)));
    await tester.pump();
    await tester.pump(StartupSnippets.appearAfter);
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text(_firstSnippet), findsOneWidget);
    expect(find.text(_secondSnippet), findsNothing);

    await tester.pump(StartupSnippets.rotateEvery);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pump(const Duration(milliseconds: 1));
    await tester.pump();

    expect(find.text(_secondSnippet), findsOneWidget);
    expect(find.text('Augustine of Hippo'), findsOneWidget);
    expect(find.text(_firstSnippet), findsNothing);

    release.complete();
    await tester.pump();
  });

  testWidgets('reduced motion shows a snippet after 2 s without a fade',
      (tester) async {
    final release = Completer<void>();

    await tester.pumpWidget(
      _localizedApp(
        disableAnimations: true,
        home: _heldGate(release),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1999));
    expect(find.text(_firstSnippet), findsNothing);

    await tester.pump(const Duration(milliseconds: 1));
    expect(find.text(_firstSnippet), findsOneWidget);

    await tester.pump(StartupSnippets.rotateEvery);
    expect(find.text(_secondSnippet), findsOneWidget);
    expect(find.text(_firstSnippet), findsNothing);

    release.complete();
    await tester.pump();
  });
}
