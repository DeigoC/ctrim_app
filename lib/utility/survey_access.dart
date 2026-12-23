import '../models/cell_group.dart';
import '../models/survey_request.dart';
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

  /// Review may open that person's answers after they have started.
  /// Placeholders stay on the list. A viewer who cannot read replies sees
  /// status only.
  static bool canOpenPersonAnswers({
    required bool canReadReplies,
    required User? person,
    required SurveyProgress? progress,
  }) {
    if (!canReadReplies) return false;
    if (person?.isPlaceholder == true) return false;
    return progress?.hasStarted == true;
  }

  /// Active groups this person may start a survey for.
  static List<CellGroup> groupsForSurveyCreate({
    required User actor,
    required Iterable<CellGroup> groups,
    required bool isGuest,
    String authId = '',
  }) {
    if (isGuest || !actor.isProfileActive) return const [];
    return [
      for (final group in groups)
        if (!group.isArchived &&
            managesCellGroupSurvey(
              actor: actor,
              group: group,
              isGuest: isGuest,
              authId: authId,
            ))
          group,
    ];
  }

  static bool canCreateSurvey({
    required User actor,
    required Iterable<CellGroup> groups,
    required bool isGuest,
    String authId = '',
  }) {
    return groupsForSurveyCreate(
      actor: actor,
      groups: groups,
      isGuest: isGuest,
      authId: authId,
    ).isNotEmpty;
  }

  /// Personal Surveys shows manage and/or shared review lists.
  static bool showsSurveyManageLists({
    required User actor,
    required Iterable<CellGroup> groups,
    required bool isGuest,
    String authId = '',
  }) {
    if (isGuest || !actor.isProfileActive) return false;
    if (actor.isAreaAdmin || actor.isLeader) return true;
    return canCreateSurvey(
      actor: actor,
      groups: groups,
      isGuest: isGuest,
      authId: authId,
    );
  }

  /// Anyone who can open review may preview the assigned person's form.
  static bool canPreviewAnswerForm({
    required User actor,
    required CellGroup group,
    required bool shareReplies,
    required bool isGuest,
    String authId = '',
  }) {
    return managesCellGroupSurvey(
          actor: actor,
          group: group,
          isGuest: isGuest,
          authId: authId,
        ) ||
        canReadReplies(
          actor: actor,
          group: group,
          shareReplies: shareReplies,
          isGuest: isGuest,
          authId: authId,
        );
  }
}
