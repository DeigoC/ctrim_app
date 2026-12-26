import 'package:ctrim_app/models/devotional_plan.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('fromMap reads the church start and current chapter', () {
    final plan = DevotionalPlan.fromMap({
      'StartBookIndex': 42,
      'StartChapter': 13,
      'StartDate': '2026-12-20',
      'Timezone': 'Europe/London',
      'CurrentBookIndex': 42,
      'CurrentChapter': 20,
      'CurrentDate': '2026-12-27',
    });
    expect(plan.hasStart, isTrue);
    expect(plan.startChapterRef?.reference, 'John 13');
    expect(plan.currentChapter, 20);
    expect(plan.toJson()['StartDate'], '2026-12-20');
  });

  test('a stored day names the chapter', () {
    final day = DevotionalDay.fromMap('2026-12-27', {
      'Date': '2026-12-27',
      'BookIndex': 42,
      'Chapter': 13,
      'BookName': 'John',
    });
    expect(day.reference, 'John 13');
    expect(day.toJson()['Timezone'], 'Europe/London');
  });
}
