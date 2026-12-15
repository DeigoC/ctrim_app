import '../models/cell_group_roster.dart';
import '../models/user.dart';

/// Active linked roster members, including placeholders. Free-text rows are
/// skipped because a survey recipient needs a person id.
List<String> defaultCellGroupSurveyRecipientIds(final CellGroupRoster roster) {
  final ids = <String>[];
  final seen = <String>{};
  for (final member in roster.activeMembers) {
    if (!member.isLinkedUser) continue;
    if (seen.add(member.userId)) ids.add(member.userId);
  }
  return ids;
}

/// Auth ids for recipients who can sign in. Placeholders are omitted.
List<String> surveyRecipientAuthIds({
  required List<String> recipientIds,
  required User? Function(String userId) userById,
}) {
  final authIds = <String>[];
  final seen = <String>{};
  for (final userId in recipientIds) {
    final authId = userById(userId)?.authID.trim() ?? '';
    if (authId.isEmpty || !seen.add(authId)) continue;
    authIds.add(authId);
  }
  return authIds;
}

bool sameStringSet(final Iterable<String> a, final Iterable<String> b) {
  final left = a.where((id) => id.isNotEmpty).toSet();
  final right = b.where((id) => id.isNotEmpty).toSet();
  return left.length == right.length && left.containsAll(right);
}

/// Submitted count against people who can sign in. Placeholders stay in the
/// recipient list but are not part of this ratio.
class SurveySubmissionTally {
  const SurveySubmissionTally({
    required this.submitted,
    required this.answerable,
  });

  final int submitted;
  final int answerable;
}

SurveySubmissionTally tallySurveySubmissions({
  required List<String> recipientIds,
  required bool Function(String userId) isPlaceholder,
  required bool Function(String userId) isSubmitted,
}) {
  var submitted = 0;
  var answerable = 0;
  for (final userId in recipientIds) {
    if (userId.isEmpty || isPlaceholder(userId)) continue;
    answerable += 1;
    if (isSubmitted(userId)) submitted += 1;
  }
  return SurveySubmissionTally(submitted: submitted, answerable: answerable);
}
