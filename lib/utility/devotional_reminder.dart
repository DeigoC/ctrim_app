import 'package:flutter/material.dart';

import '../models/devotional_journal.dart';

/// Clock helpers for the member's own devotionals reminder.
class DevotionalReminder {
  DevotionalReminder._();

  static const String defaultTime = DevotionalMember.defaultReminderTime;

  static String normalizeTime(final String raw) =>
      DevotionalMember.normalizeReminderTime(raw);

  static TimeOfDay timeOfDay(final String raw) {
    final clock = normalizeTime(raw);
    final parts = clock.split(':');
    return TimeOfDay(
      hour: int.parse(parts[0]),
      minute: int.parse(parts[1]),
    );
  }

  static String fromTimeOfDay(final TimeOfDay time) {
    return '${time.hour.toString().padLeft(2, '0')}:'
        '${time.minute.toString().padLeft(2, '0')}';
  }
}
