import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:ctrim_app/models/user.dart';
import 'package:ctrim_app/models/user_tag.dart';
import 'package:ctrim_app/pages/personal/select_users_page.dart';
import 'package:ctrim_app/src/localization/app_localizations.dart';
import 'package:ctrim_app/utility/app_context.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late SharedPreferences prefs;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
  });

  User person({
    required String id,
    required String forname,
    String surname = 'Estareja',
    String location = 'Belfast',
    required List<String> tagIDs,
  }) {
    return User(
      id: id,
      forname: forname,
      surname: surname,
      location: location,
      authID: 'auth-$id',
      tagIDs: tagIDs,
    );
  }

  Future<void> pumpPicker(
    WidgetTester tester, {
    required double width,
    required List<User> users,
    List<String>? selectedUIDs,
    int? maxSelection,
    bool includeCurrentUser = false,
  }) async {
    final tags = [
      UserTag(id: 'worship', name: 'Worship Team', color: '#6B4EAA'),
      UserTag(id: 'speaker', name: 'Speaker', color: '#C46B2C'),
      UserTag(id: 'usher', name: 'Usher', color: '#3D5A80'),
      UserTag(id: 'kids', name: 'Kids Ministry', color: '#C45C7A'),
    ];
    final me = User(
      id: 'me',
      forname: 'Pat',
      surname: 'Admin',
      location: 'Belfast',
      authID: 'me',
    );
    final appContext = AppContext(
      prefInstance: prefs,
      cacheDir: null,
      appDir: null,
      allUsers: users,
      allTags: tags,
      user: me,
    );

    tester.view.physicalSize = Size(width, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ChangeNotifierProvider<AppContext>.value(
        value: appContext,
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: ThemeData(
            useMaterial3: true,
            colorSchemeSeed: Colors.blue,
            brightness: Brightness.dark,
          ),
          home: SelectUsersPage(
            selectedUIDs: selectedUIDs ?? users.map((user) => user.id).toList(),
            maxSelection: maxSelection,
            includeCurrentUser: includeCurrentUser,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Checkbox checkboxFor(WidgetTester tester, String name) {
    final tile = find.widgetWithText(ListTile, name);
    return tester.widget<Checkbox>(
      find.descendant(of: tile, matching: find.byType(Checkbox)),
    );
  }

  Finder wideCardFor(String name) {
    return find.ancestor(
      of: find.text(name),
      matching: find.byWidgetPredicate(
        (widget) =>
            widget is Material && widget.clipBehavior == Clip.antiAlias,
      ),
    );
  }

  testWidgets('wide picker card fits a person with tags', (tester) async {
    await pumpPicker(
      tester,
      width: 1200,
      users: [
        person(id: 'jean', forname: 'Jean', tagIDs: ['worship', 'speaker']),
      ],
    );
    expect(find.text('Jean Estareja'), findsOneWidget);
    expect(find.text('Speaker'), findsOneWidget);
    expect(find.text('+1'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('hides the signed-in user unless includeCurrentUser is on', (
    tester,
  ) async {
    final me = person(id: 'me', forname: 'Pat', surname: 'Admin', tagIDs: []);
    final jean = person(id: 'jean', forname: 'Jean', tagIDs: []);

    await pumpPicker(
      tester,
      width: 400,
      selectedUIDs: const [],
      users: [me, jean],
    );
    expect(find.text('Jean Estareja'), findsOneWidget);
    expect(find.text('Pat Admin'), findsNothing);

    await pumpPicker(
      tester,
      width: 400,
      selectedUIDs: const [],
      includeCurrentUser: true,
      users: [me, jean],
    );
    expect(find.text('Jean Estareja'), findsOneWidget);
    expect(find.text('Pat Admin'), findsOneWidget);

    await tester.tap(find.widgetWithText(ListTile, 'Pat Admin'));
    await tester.pumpAndSettle();
    expect(checkboxFor(tester, 'Pat Admin').value, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('wide picker card fits a person with many tags', (tester) async {
    await pumpPicker(
      tester,
      width: 1200,
      users: [
        person(
          id: 'jean',
          forname: 'Jean',
          tagIDs: ['worship', 'speaker', 'usher', 'kids'],
        ),
      ],
    );
    expect(find.text('Jean Estareja'), findsOneWidget);
    expect(tester.getSize(wideCardFor('Jean Estareja')).height, 108);
    expect(tester.takeException(), isNull);
  });

  testWidgets('wide picker groups people by surname letter', (tester) async {
    await pumpPicker(
      tester,
      width: 1200,
      users: [
        person(
          id: 'zoe',
          forname: 'Zoe',
          surname: 'Young',
          tagIDs: ['worship'],
        ),
        person(
          id: 'amy',
          forname: 'Amy',
          surname: 'Adams',
          tagIDs: ['speaker'],
        ),
      ],
    );

    expect(find.text('A'), findsOneWidget);
    expect(find.text('Y'), findsOneWidget);
    final amyTop = tester.getTopLeft(find.text('Amy Adams')).dy;
    final zoeTop = tester.getTopLeft(find.text('Zoe Young')).dy;
    expect(amyTop, lessThan(zoeTop));
    expect(tester.takeException(), isNull);
  });

  testWidgets('narrow picker row fits a person with tags', (tester) async {
    await pumpPicker(
      tester,
      width: 400,
      users: [
        person(id: 'jean', forname: 'Jean', tagIDs: ['worship', 'speaker']),
      ],
    );
    expect(find.text('Jean Estareja'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('location and team filters open in a sheet', (tester) async {
    await pumpPicker(
      tester,
      width: 1200,
      users: [
        person(id: 'jean', forname: 'Jean', tagIDs: ['worship']),
      ],
    );

    expect(find.text('Portadown'), findsNothing);
    await tester.tap(find.byTooltip('Refine & sort'));
    await tester.pumpAndSettle();

    expect(find.text('Portadown'), findsOneWidget);
    expect(find.text('Serving'), findsWidgets);
    expect(find.text('Selected'), findsWidgets);
    expect(find.text('Worship Team'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Selected filter lists only people already ticked', (tester) async {
    await pumpPicker(
      tester,
      width: 400,
      selectedUIDs: const ['cara'],
      users: [
        person(id: 'amy', forname: 'Amy', surname: 'Adams', tagIDs: []),
        person(id: 'ben', forname: 'Ben', surname: 'Campbell', tagIDs: []),
        person(
          id: 'cara',
          forname: 'Cara',
          surname: 'Campbell',
          location: 'Portadown',
          tagIDs: [],
        ),
      ],
    );

    expect(find.text('Amy Adams'), findsOneWidget);
    expect(find.text('Ben Campbell'), findsOneWidget);
    expect(find.text('Cara Campbell'), findsNothing);

    await tester.tap(find.widgetWithText(FilterChip, 'Selected'));
    await tester.pumpAndSettle();

    expect(find.text('Amy Adams'), findsNothing);
    expect(find.text('Ben Campbell'), findsNothing);
    expect(find.text('Cara Campbell'), findsOneWidget);
    expect(find.text('Showing: Selected'), findsOneWidget);

    await tester.tap(find.widgetWithText(ListTile, 'Cara Campbell'));
    await tester.pumpAndSettle();

    expect(find.text('Cara Campbell'), findsNothing);
    expect(find.text('No people selected yet'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilterChip, 'Selected'));
    await tester.pumpAndSettle();

    expect(find.text('Amy Adams'), findsOneWidget);
    expect(find.text('Ben Campbell'), findsOneWidget);
    expect(find.text('Cara Campbell'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('surname header selects and clears that family only', (
    tester,
  ) async {
    await pumpPicker(
      tester,
      width: 400,
      selectedUIDs: const ['ben'],
      users: [
        person(id: 'amy', forname: 'Amy', surname: 'Adams', tagIDs: []),
        person(id: 'ben', forname: 'Ben', surname: 'Campbell', tagIDs: []),
        person(id: 'cara', forname: 'Cara', surname: 'Campbell', tagIDs: []),
        person(id: 'dan', forname: 'Dan', surname: 'Campbell', tagIDs: []),
      ],
    );

    expect(find.text('Campbell'), findsOneWidget);
    expect(find.byTooltip('Select Adams'), findsNothing);
    expect(checkboxFor(tester, 'Amy Adams').value, isFalse);
    expect(checkboxFor(tester, 'Ben Campbell').value, isTrue);
    expect(
      tester
          .widget<Checkbox>(
            find.descendant(
              of: find.byTooltip('Select Campbell'),
              matching: find.byType(Checkbox),
            ),
          )
          .value,
      isNull,
    );

    await tester.tap(find.byTooltip('Select Campbell'));
    await tester.pumpAndSettle();

    expect(checkboxFor(tester, 'Amy Adams').value, isFalse);
    expect(checkboxFor(tester, 'Ben Campbell').value, isTrue);
    expect(checkboxFor(tester, 'Cara Campbell').value, isTrue);
    expect(checkboxFor(tester, 'Dan Campbell').value, isTrue);

    await tester.tap(find.byTooltip('Unselect Campbell'));
    await tester.pumpAndSettle();

    expect(checkboxFor(tester, 'Ben Campbell').value, isFalse);
    expect(checkboxFor(tester, 'Cara Campbell').value, isFalse);
    expect(checkboxFor(tester, 'Dan Campbell').value, isFalse);
    expect(checkboxFor(tester, 'Amy Adams').value, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('capped picker does not offer a surname group', (tester) async {
    await pumpPicker(
      tester,
      width: 400,
      selectedUIDs: const [],
      maxSelection: 3,
      users: [
        person(id: 'ben', forname: 'Ben', surname: 'Campbell', tagIDs: []),
        person(id: 'cara', forname: 'Cara', surname: 'Campbell', tagIDs: []),
      ],
    );

    expect(find.byTooltip('Select Campbell'), findsNothing);
    expect(find.text('Ben Campbell'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('wide picker keeps a surname group above the cards', (
    tester,
  ) async {
    await pumpPicker(
      tester,
      width: 1200,
      selectedUIDs: const [],
      users: [
        person(id: 'ada', forname: 'Ada', surname: 'Cain', tagIDs: []),
        person(id: 'ben', forname: 'Ben', surname: 'Campbell', tagIDs: [
          'worship',
          'speaker',
        ]),
        person(id: 'cara', forname: 'Cara', surname: 'Campbell', tagIDs: []),
      ],
    );

    final bar = tester.getRect(
      find.descendant(
        of: find.byTooltip('Select Campbell'),
        matching: find.byType(InkWell),
      ),
    );
    final above = tester.getRect(wideCardFor('Ada Cain'));
    final familyCard = tester.getRect(wideCardFor('Ben Campbell'));

    expect(bar.top - above.bottom, greaterThanOrEqualTo(16));
    expect(familyCard.top - bar.bottom, greaterThanOrEqualTo(12));
    expect(tester.getSize(wideCardFor('Ben Campbell')).height, 108);
    expect(tester.takeException(), isNull);
  });
}
