import '../models/cell_group.dart';
import '../models/user.dart';

/// Who may create, review, and answer a cell-group survey.
///
/// Firestore rules are the privacy boundary. These checks keep the screens
/// aligned with that boundary: listed leaders always review their group;
/// [User.isLeader] reviews only when sharing is on; an area admin who is not
/// a listed leader can flip sharing and still cannot read replies while it
/// is off.
class SurveyAccess {
  static bool managesCellGroupSurvey({
    required User actor,
    required CellGroup group,
    required bool isGuest,
    String authId = '',
  }) {
    if (isGuest || !actor.isProfileActive) return false;
    if (actor.isAreaAdmin) return true;
    if (group.isLeaderUser(actor.id)) return true;
    return group.isLeaderAuth(authId.trim());
  }

  static bool canReadReplies({
    required User actor,
    required CellGroup group,
    required bool shareReplies,
    required bool isGuest,
    String authId = '',
  }) {
    if (isGuest || !actor.isProfileActive) return false;
    if (group.isLeaderUser(actor.id) || group.isLeaderAuth(authId.trim())) {
      return true;
    }
    return shareReplies && actor.isLeader;
  }

  static bool canAnswer({
    required User actor,
    required bool isGuest,
    required List<String> recipientIds,
  }) {
    if (isGuest || !actor.isProfileActive || actor.isPlaceholder) return false;
    if (actor.authID.trim().isEmpty) return false;
    return recipientIds.contains(actor.id);
  }
}
