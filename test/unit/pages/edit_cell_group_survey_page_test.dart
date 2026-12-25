import 'package:ctrim_app/models/cell_group.dart';
import 'package:ctrim_app/models/cell_group_roster.dart';
import 'package:ctrim_app/models/survey_request.dart';
import 'package:ctrim_app/models/user.dart';
import 'package:ctrim_app/pages/cell_groups/edit_cell_group_survey_page.dart';
import 'package:ctrim_app/src/localization/app_localizations.dart';
import 'package:ctrim_app/utility/app_context.dart';
import 'package:ctrim_app/utility/cell_group_roster_cache.dart';
import 'package:ctrim_app/utility/survey_session_cache.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late SharedPreferences prefs;

  final group = CellGroup(
    id: 'cg-1',
    name: 'Tuesday',
    leaderUserIds: const ['lead-1'],
    leaderAuthIds: const ['auth-lead'],
  );
  final leader = User(
    id: 'lead-1',
    forname: 'Lee',
    surname: 'Leader',
    authID: 'auth-lead',
  );
  final existing = SurveyRequest(
    id: 'survey-1',
    cellGroupId: 'cg-1',
    title: 'Cell night',
    questions: [
      SurveyQuestion(id: 'q1', prompt: 'What stayed with you?'),
    ],
    recipientIds: const ['lead-1'],
    recipientAuthIds: const ['auth-lead'],
    managerAuthIds: const ['auth-lead'],
    createdByUserId: 'lead-1',
  );

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    SurveySessionCache.resetForTesting();
    CellGroupRosterCache.put(
      group.id,
      CellGroupRoster(
        members: [
          CellGroupRosterMember(userId: leader.id, displayName: 'Lee Leader'),
        ],
      ),
    );
  });

  tearDown(() {
    CellGroupRosterCache.invalidate();
    SurveySessionCache.resetForTesting();
  });

  Future<void> pumpEditor(
    WidgetTester tester, {
    SurveyRequest? survey,
  }) async {
    final appContext = AppContext(
      prefInstance: prefs,
      cacheDir: null,
      appDir: null,
      user: leader,
      allUsers: [leader],
    );
    await tester.pumpWidget(
      ChangeNotifierProvider<AppContext>.value(
        value: appContext,
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: EditCellGroupSurveyPage(group: group, existing: survey),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tapSave(WidgetTester tester) async {
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -1600));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save survey'));
    await tester.pumpAndSettle();
  }

  testWidgets('create hides the submit-again switch', (tester) async {
    await pumpEditor(tester);

    expect(find.text('New survey'), findsOneWidget);
    expect(find.text('Let people submit again'), findsNothing);
    expect(find.text('Members can read submissions'), findsOneWidget);
  });

  testWidgets('edit save asks whether to unlock submissions', (tester) async {
    await pumpEditor(tester, survey: existing);

    expect(find.text('Let people submit again'), findsOneWidget);
    await tapSave(tester);

    expect(find.text('Unlock submissions?'), findsOneWidget);
    expect(find.text('Unlock submissions'), findsOneWidget);
    expect(find.text('Leave them as they are'), findsOneWidget);
  });

  testWidgets('save refuses a survey with every question optional',
      (tester) async {
    await pumpEditor(
      tester,
      survey: SurveyRequest(
        id: 'survey-1',
        cellGroupId: 'cg-1',
        title: 'Cell night',
        questions: [
          SurveyQuestion(
            id: 'q1',
            prompt: 'Anything else?',
            required: false,
          ),
        ],
        recipientIds: const ['lead-1'],
        recipientAuthIds: const ['auth-lead'],
        managerAuthIds: const ['auth-lead'],
        createdByUserId: 'lead-1',
      ),
    );

    await tapSave(tester);

    expect(find.text('Keep at least one question required.'), findsOneWidget);
    expect(find.text('Unlock submissions?'), findsNothing);
  });

  testWidgets('question card shows answer type and starts as short text',
      (tester) async {
    await pumpEditor(tester);

    expect(find.text('Answer type'), findsOneWidget);
    expect(find.text('Short text'), findsOneWidget);
  });

  testWidgets('save refuses a choice question without two labelled options',
      (tester) async {
    await pumpEditor(
      tester,
      survey: SurveyRequest(
        id: 'survey-1',
        cellGroupId: 'cg-1',
        title: 'Cell night',
        questions: [
          SurveyQuestion(
            id: 'q1',
            prompt: 'Which night?',
            type: SurveyQuestionType.singleChoice,
            options: [
              SurveyOption(id: 'a', label: 'Tuesday'),
              SurveyOption(id: 'b', label: ''),
            ],
          ),
        ],
        recipientIds: const ['lead-1'],
        recipientAuthIds: const ['auth-lead'],
        managerAuthIds: const ['auth-lead'],
        createdByUserId: 'lead-1',
      ),
    );

    await tapSave(tester);

    expect(
      find.text(
        'Choice and ranking questions need at least two options, each with a label.',
      ),
      findsOneWidget,
    );
    expect(find.text('Unlock submissions?'), findsNothing);
  });
}
