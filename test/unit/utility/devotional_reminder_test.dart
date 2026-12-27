import 'package:ctrim_app/utility/devotional_reminder.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('normalises a London clock and round-trips TimeOfDay', () {
    expect(DevotionalReminder.normalizeTime('7:05'), '07:05');
    expect(DevotionalReminder.normalizeTime('bad'), '07:00');
    expect(
      DevotionalReminder.fromTimeOfDay(const TimeOfDay(hour: 8, minute: 30)),
      '08:30',
    );
    expect(
      DevotionalReminder.timeOfDay('08:30'),
      const TimeOfDay(hour: 8, minute: 30),
    );
  });
}
