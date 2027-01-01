import 'package:ctrim_app/utility/devotional_london_date.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('winter London date matches UTC', () {
    expect(
      DevotionalLondonDate.todayIso(DateTime.utc(2026, 1, 15, 23, 30)),
      '2026-01-15',
    );
  });

  test('summer London rolls after 23:00 UTC', () {
    expect(
      DevotionalLondonDate.todayIso(DateTime.utc(2026, 7, 15, 23, 30)),
      '2026-07-16',
    );
  });

  test('the late window is today plus the previous seven dates', () {
    expect(
      DevotionalLondonDate.recentWindow(today: '2026-12-27'),
      [
        '2026-12-27',
        '2026-12-26',
        '2026-12-25',
        '2026-12-24',
        '2026-12-23',
        '2026-12-22',
        '2026-12-21',
        '2026-12-20',
      ],
    );
    expect(
      DevotionalLondonDate.inLateWindow('2026-12-20', today: '2026-12-27'),
      isTrue,
    );
    expect(
      DevotionalLondonDate.inLateWindow('2026-12-19', today: '2026-12-27'),
      isFalse,
    );
    expect(
      DevotionalLondonDate.inLateWindow('2026-12-28', today: '2026-12-27'),
      isFalse,
    );
  });

  test('the writing-page preview is the past three dates until expanded', () {
    expect(
      DevotionalLondonDate.recentPreview(today: '2026-12-27', expanded: false),
      ['2026-12-27', '2026-12-26', '2026-12-25'],
    );
    expect(
      DevotionalLondonDate.recentPreview(today: '2026-12-27', expanded: true),
      DevotionalLondonDate.recentWindow(today: '2026-12-27'),
    );
    expect(
      DevotionalLondonDate.recentPreviewHides(
        '2026-12-24',
        today: '2026-12-27',
      ),
      isTrue,
    );
    expect(
      DevotionalLondonDate.recentPreviewHides(
        '2026-12-26',
        today: '2026-12-27',
      ),
      isFalse,
    );
  });
}
