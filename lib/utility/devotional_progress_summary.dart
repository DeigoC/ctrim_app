import '../models/devotional_journal.dart';
import 'devotional_london_date.dart';

/// One London plan date on the profile banner. No note text.
class DevotionalProgressDay {
  const DevotionalProgressDay({
    required this.date,
    required this.submitted,
    required this.started,
  });

  final String date;
  final bool submitted;
  final bool started;
}

/// Recent-window submitted / not submitted days for a profile.
class DevotionalProgressSummary {
  const DevotionalProgressSummary({
    required this.days,
    required this.visible,
  });

  /// Newest first, today plus the previous 7 London dates.
  final List<DevotionalProgressDay> days;

  /// Own opted-in journal, or any progress in the window.
  final bool visible;

  int get submittedCount => days.where((day) => day.submitted).length;

  int get totalDays => days.length;

  static DevotionalProgressSummary fromProgress({
    required Map<String, DevotionalProgress> progress,
    required bool ownOptedIn,
    String? today,
  }) {
    final window = DevotionalLondonDate.recentWindow(today: today);
    final days = [
      for (final date in window)
        DevotionalProgressDay(
          date: date,
          submitted: progress[date]?.submitted == true,
          started: progress[date]?.started == true,
        ),
    ];
    final anyProgress = days.any((day) => day.started || day.submitted);
    return DevotionalProgressSummary(
      days: days,
      visible: ownOptedIn || anyProgress,
    );
  }
}
