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

  /// Signed-in viewers may see submitted / not submitted days. Guests cannot.
  /// The viewed profile must be active and not a placeholder.
  static bool showsProfileProgress({
    required bool guest,
    required bool profileActive,
    required bool placeholder,
  }) {
    return !guest && profileActive && !placeholder;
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

  /// Personal list and cell-group week grid. Ordinary members stay on profiles.
  static bool showsLeaderReview({
    required User user,
    required bool guest,
    required Iterable<CellGroup> groups,
  }) {
    if (!showsJournal(
      guest: guest,
      profileActive: user.isProfileActive,
      placeholder: user.isPlaceholder,
    )) {
      return false;
    }
    return user.isLeader || isListedLeader(user: user, groups: groups);
  }

  /// Groups this viewer may open on the Personal review list.
  static List<CellGroup> reviewGroups({
    required User viewer,
    required Iterable<CellGroup> catalogue,
  }) {
    final groups = <CellGroup>[];
    for (final group in catalogue) {
      if (group.isArchived) continue;
      if (viewer.isAreaAdmin || viewer.isLeader) {
        groups.add(group);
        continue;
      }
      if (group.isLeaderUser(viewer.id) ||
          (viewer.authID.isNotEmpty && group.isLeaderAuth(viewer.authID))) {
        groups.add(group);
      }
    }
    groups.sort((a, b) {
      final aLed = _viewerLeads(viewer, a);
      final bLed = _viewerLeads(viewer, b);
      if (aLed != bLed) return aLed ? -1 : 1;
      return a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });
    return List<CellGroup>.unmodifiable(groups);
  }

  static bool _viewerLeads(User viewer, CellGroup group) {
    if (group.isLeaderUser(viewer.id)) return true;
    return viewer.authID.isNotEmpty && group.isLeaderAuth(viewer.authID);
  }

  /// Area admins, and listed leaders of a group [target] currently belongs to.
  /// [targetGroups] must be that person's current groups, not the whole catalogue.
  static bool canOpenNotes({
    required User viewer,
    required bool guest,
    required String targetUserId,
    required Iterable<CellGroup> targetGroups,
  }) {
    if (guest ||
        !viewer.isProfileActive ||
        viewer.isPlaceholder ||
        targetUserId.isEmpty) {
      return false;
    }
    if (viewer.id == targetUserId) return false;
    if (viewer.isAreaAdmin) return true;
    return isListedLeader(user: viewer, groups: targetGroups);
  }
}
