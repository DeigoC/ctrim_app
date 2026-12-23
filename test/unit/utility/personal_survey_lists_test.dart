import 'package:ctrim_app/models/survey_request.dart';
import 'package:ctrim_app/utility/personal_survey_lists.dart';
import 'package:flutter_test/flutter_test.dart';

SurveyRequest _survey(String id, {bool share = false}) {
  return SurveyRequest(
    id: id,
    cellGroupId: 'cg',
    title: id,
    shareReplies: share,
  );
}

void main() {
  test('shared review drops surveys already on the manage list', () {
    final managed = _survey('run', share: true);
    final sharedOnly = _survey('shared', share: true);
    final lists = splitPersonalSurveyLists(
      assigned: [_survey('ask')],
      managed: [managed],
      shared: [managed, sharedOnly],
    );

    expect(lists.assigned.map((s) => s.id), ['ask']);
    expect(lists.managed.map((s) => s.id), ['run']);
    expect(lists.sharedReview.map((s) => s.id), ['shared']);
    expect(lists.isEmpty, isFalse);
  });

  test('empty lists stay empty', () {
    final lists = splitPersonalSurveyLists(
      assigned: const [],
      managed: const [],
      shared: const [],
    );
    expect(lists.isEmpty, isTrue);
  });
}
