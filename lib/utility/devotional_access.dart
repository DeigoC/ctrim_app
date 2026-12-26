import '../models/cell_group.dart';
import '../models/user.dart';

/// Who may open or start the Personal journal.
class DevotionalAccess {
  DevotionalAccess._();

  static bool showsJournal({
    required bool guest,
    required bool profileActive,
    required bool placeholder,
  }) {
    return !guest && profileActive && !placeholder;
  }

  /// Ordinary members need a cell group to begin. Listed leaders and
  /// [User.isLeader] may start without a group. After opt-in they may continue.
  static bool canStart({
    required User user,
    required bool guest,
    required bool belongsToCellGroup,
    required bool listedLeader,
  }) {
    if (!showsJournal(
      guest: guest,
      profileActive: user.isProfileActive,
      placeholder: user.isPlaceholder,
    )) {
      return false;
    }
    if (user.isLeader || listedLeader || belongsToCellGroup) return true;
    return false;
  }

  static bool isListedLeader({
    required User user,
    required Iterable<CellGroup> groups,
  }) {
    for (final group in groups) {
      if (group.isArchived) continue;
      if (group.isLeaderUser(user.id)) return true;
      if (user.authID.isNotEmpty && group.isLeaderAuth(user.authID)) {
        return true;
      }
    }
    return false;
  }
}
