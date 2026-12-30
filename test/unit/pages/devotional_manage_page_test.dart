import 'package:ctrim_app/models/devotional_plan.dart';
import 'package:ctrim_app/models/user.dart';
import 'package:ctrim_app/pages/personal/devotional_manage_page.dart';
import 'package:ctrim_app/src/localization/app_localizations.dart';
import 'package:ctrim_app/utility/app_context.dart';
import 'package:ctrim_app/utility/devotional_london_date.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late SharedPreferences prefs;
  final today = DevotionalLondonDate.todayIso();
  final admin = User(
    id: 'admin-1',
    forname: 'Ada',
    surname: 'Admin',
    authID: 'auth-admin',
    isAreaAdmin: true,
  );
  final member = User(
    id: 'member-1',
    forname: 'Mel',
    surname: 'Member',
    authID: 'auth-member',
  );

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    debugDevotionalManageFetchPlan = () async => DevotionalPlan(
          startBookIndex: 42,
          startChapter: 13,
          startDate: today,
        );
    debugDevotionalManageFetchDay = (_) async => DevotionalDay(
          date: today,
          bookIndex: 42,
          chapter: 13,
          bookName: 'John',
        );
    debugDevotionalManageWriteToday = () async {};
  });

  tearDown(() {
    debugDevotionalManageFetchPlan = null;
    debugDevotionalManageFetchDay = null;
    debugDevotionalManageWriteToday = null;
  });

  Future<void> pumpPage(WidgetTester tester, {required User user}) async {
    final appContext = AppContext(
      prefInstance: prefs,
      cacheDir: null,
      appDir: null,
      user: user,
    );
    await tester.pumpWidget(
      ChangeNotifierProvider<AppContext>.value(
        value: appContext,
        child: MaterialApp(
          localizationsDelegates: const [
            ...AppLocalizations.localizationsDelegates,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: const DevotionalManagePage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('an area admin sees the reading plan and who has submitted',
      (tester) async {
    await pumpPage(tester, user: admin);
    expect(find.text('Manage devotionals'), findsOneWidget);
    expect(find.text('Reading plan'), findsOneWidget);
    expect(find.text('John 13'), findsOneWidget);
    expect(find.text('Set today\'s chapter'), findsOneWidget);
    expect(find.text('Write today\'s chapter'), findsOneWidget);
    expect(find.text('Who has submitted'), findsOneWidget);
    expect(find.text('See who has submitted'), findsOneWidget);
  });

  testWidgets('a member cannot open manage devotionals', (tester) async {
    await pumpPage(tester, user: member);
    expect(find.text('Only an area admin can manage devotionals.'),
        findsOneWidget);
    expect(find.text('Reading plan'), findsNothing);
  });
}
