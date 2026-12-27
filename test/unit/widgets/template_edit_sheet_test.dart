import 'package:ctrim_app/src/localization/app_localizations.dart';
import 'package:ctrim_app/widgets/posts/template_edit_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> pumpSheet(
    WidgetTester tester, {
    required bool canArrange,
    VoidCallback? onArrangeSchedule,
  }) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: TemplateEditSheet(
            onEditAbout: () {},
            onAddSchedule: () {},
            onArrangeSchedule: onArrangeSchedule ?? () {},
            onEditMedia: () {},
            canArrange: canArrange,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('template sheet keeps content and schedule, and omits Save',
      (tester) async {
    var about = 0;
    var media = 0;
    var added = 0;
    var arranged = 0;

    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: TemplateEditSheet(
            onEditAbout: () => about++,
            onAddSchedule: () => added++,
            onArrangeSchedule: () => arranged++,
            onEditMedia: () => media++,
            canArrange: true,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Edit template'), findsOneWidget);
    expect(find.text('Edit About'), findsOneWidget);
    expect(find.text('Edit Media'), findsOneWidget);
    expect(find.text('Add Schedule'), findsOneWidget);
    expect(find.text('Arrange schedule'), findsOneWidget);
    expect(find.text('Save template'), findsNothing);
    expect(find.text('Save'), findsNothing);

    await tester.tap(find.text('Edit About'));
    await tester.tap(find.text('Edit Media'));
    await tester.tap(find.text('Add Schedule'));
    await tester.tap(find.text('Arrange schedule'));
    expect(about, 1);
    expect(media, 1);
    expect(added, 1);
    expect(arranged, 1);
  });

  testWidgets('template sheet hides Arrange until roles exist', (tester) async {
    await pumpSheet(tester, canArrange: false);

    expect(find.text('Add Schedule'), findsOneWidget);
    expect(find.text('Arrange schedule'), findsNothing);
  });
}
