import '../models/cell_group.dart';
import '../models/cell_group_roster.dart';
import '../models/devotional_journal.dart';
import '../models/user.dart';
import 'devotional_london_date.dart';
import 'devotional_progress_summary.dart';

/// One person on a leader week grid. Progress only until notes are opened.
class DevotionalReviewPerson {
  const DevotionalReviewPerson({
    required this.userId,
    required this.summary,
    this.user,
  });

  final String userId;
  final User? user;
  final DevotionalProgressSummary summary;
}

/// People and day window for the shared week grid.
class DevotionalReview {
  DevotionalReview._();

  /// Oldest first, so the grid reads left to right across the week.
  static List<String> weekDates({String? today}) {
    return DevotionalLondonDate.recentWindow(today: today).reversed.toList();
  }

  /// Active linked roster members plus listed leaders of [group].
  static List<String> peopleIdsForGroup({
    required CellGroup group,
    required CellGroupRoster? roster,
  }) {
    final ids = <String>{
      for (final id in group.leaderUserIds)
        if (id.trim().isNotEmpty) id.trim(),
    };
    if (roster != null) {
      for (final member in roster.activeMembers) {
        if (member.isLinkedUser) ids.add(member.userId);
      }
    }
    return ids.toList();
  }

  static bool includeProfile(User? user) {
    if (user == null) return true;
    return user.isProfileActive && !user.isPlaceholder;
  }

  static DevotionalProgressSummary summaryFor({
    required Map<String, DevotionalProgress> progress,
    String? today,
  }) {
    return DevotionalProgressSummary.fromProgress(
      progress: progress,
      ownOptedIn: true,
      today: today,
    );
  }
}
