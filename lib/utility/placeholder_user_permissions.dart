import '../models/user.dart';

/// Whether [user] may sign in with a linked Auth account.
bool canSignInWithVolunteerProfile(User user) => user.isProfileActive;

/// Whether [user] should appear in pickers for new assignments.
bool isSelectableVolunteerProfile(User user) => user.isProfileActive;

/// Whether [actor] may mint a placeholder `users` profile (CF create).
///
/// Leaders and above (incl. area admin), author of the post that opened the
/// picker, or a leader of the cell group that opened the picker.
bool canCreatePlaceholderUser({
  required User actor,
  String? postAuthorUid,
  bool isCellGroupLeader = false,
}) {
  if (actor.isLeader) return true;
  if (isCellGroupLeader) return true;
  if (postAuthorUid != null &&
      postAuthorUid.isNotEmpty &&
      postAuthorUid == actor.id) {
    return true;
  }
  return false;
}

/// Whether [actor] may edit name (and similar safe fields) on [target].
///
/// Area admin: any profile. Otherwise only while [target] is still a
/// placeholder: the creator, or a listed leader of a cell group whose
/// active roster includes [target] ([leadsCellGroupContainingTarget]).
bool canEditPlaceholderProfile({
  required User actor,
  required User target,
  bool leadsCellGroupContainingTarget = false,
}) {
  if (actor.isAreaAdmin) return true;
  if (!target.isPlaceholder) return false;
  if (target.createdByUserID.isNotEmpty && target.createdByUserID == actor.id) {
    return true;
  }
  return leadsCellGroupContainingTarget;
}

/// Whether [actor] may Link / Reassign Auth on [target].
///
/// While still a placeholder (unlinked): creator, area admin, or a listed
/// leader of a cell group whose active roster includes [target].
/// After a successful link (`IsPlaceholder` false / Auth set): area admin only.
bool canLinkPlaceholderAuth({
  required User actor,
  required User target,
  bool leadsCellGroupContainingTarget = false,
}) {
  if (actor.isAreaAdmin) return true;
  if (!target.isPlaceholder) return false;
  if (target.authID.isNotEmpty) return false;
  if (target.createdByUserID.isNotEmpty && target.createdByUserID == actor.id) {
    return true;
  }
  return leadsCellGroupContainingTarget;
}

/// Whether [actor] may unlink Auth from [target] (area admin only).
bool canUnlinkUserAuth({required User actor}) => actor.isAreaAdmin;

/// Whether [actor] may merge [placeholder] into [survivor].
///
/// Area admin only. Source must still be a placeholder. Survivor may still be
/// a placeholder (same person, not registered yet) or a linked profile.
bool canMergePlaceholderIntoUser({
  required User actor,
  required User placeholder,
  User? survivor,
}) {
  if (!actor.isAreaAdmin) return false;
  if (!placeholder.isPlaceholder) return false;
  if (survivor == null) return true;
  if (survivor.id == placeholder.id) return false;
  return true;
}

/// Picker-minted placeholders (have a creator). Used to decide whether a
/// non-admin should see the People directory "Placeholders" filter chip.
bool isTransientVolunteerPlaceholder(User user) {
  if (!user.isPlaceholder) return false;
  return user.createdByUserID.trim().isNotEmpty;
}

/// Whether [user] should appear in the People directory for [viewer]
/// given the placeholders filter.
///
/// Off: all members the viewer may see — active profiles plus viewer-visible
/// placeholders (created by them, on a cell group they lead, or any
/// placeholder for area admins). On: placeholders only — same visibility
/// rules, excluding linked / non-placeholder rows.
///
/// Serving and Placeholders together is not this flag. Leave it off and use
/// `PeopleDirectoryQuery.matchesShowFilter` so serving members stay in the list.
bool isVisibleInVolunteerDirectory({
  required User user,
  required User viewer,
  required bool placeholdersOnly,
  bool showInactive = false,
  bool leadsCellGroupContainingUser = false,
}) {
  if (placeholdersOnly) {
    if (!user.isPlaceholder) return false;
    return _viewerCanSeePlaceholder(
      user: user,
      viewer: viewer,
      leadsCellGroupContainingUser: leadsCellGroupContainingUser,
    );
  }

  if (user.isPlaceholder) {
    return _viewerCanSeePlaceholder(
      user: user,
      viewer: viewer,
      leadsCellGroupContainingUser: leadsCellGroupContainingUser,
    );
  }

  if (!user.isProfileActive) {
    return showInactive && viewer.isAreaAdmin;
  }
  return true;
}

bool _viewerCanSeePlaceholder({
  required User user,
  required User viewer,
  required bool leadsCellGroupContainingUser,
}) {
  if (viewer.isAreaAdmin) return true;
  if (user.createdByUserID == viewer.id) return true;
  return leadsCellGroupContainingUser;
}

/// Whether a permalink (`/people/:id`) may show [user] to [viewer].
///
/// In-app directory taps pass the [User] as router extra and skip this check.
/// Cold links use the unfiltered directory rule: active profiles, plus
/// viewer-visible placeholders and (for area admins) inactive profiles.
bool canOpenPersonPermalink({
  required User user,
  required User viewer,
  bool leadsCellGroupContainingUser = false,
}) {
  if (viewer.id == user.id && viewer.id.compareTo('0') != 0) {
    return true;
  }
  return isIncludedInUnfilteredPeopleSearch(
    user: user,
    viewer: viewer,
    leadsCellGroupContainingUser: leadsCellGroupContainingUser,
  );
}

/// Whether [user] should appear in a name search that ignores refine filters
/// (location, serving, roles, tags, placeholders-only).
///
/// Includes active profiles at any location, viewer-visible placeholders, and
/// (for area admins) hidden/archived profiles — so organisers do not mint a
/// duplicate when someone is filtered out of the directory.
bool isIncludedInUnfilteredPeopleSearch({
  required User user,
  required User viewer,
  bool leadsCellGroupContainingUser = false,
}) {
  if (user.isPlaceholder) {
    return _viewerCanSeePlaceholder(
      user: user,
      viewer: viewer,
      leadsCellGroupContainingUser: leadsCellGroupContainingUser,
    );
  }
  if (!user.isProfileActive) {
    return viewer.isAreaAdmin;
  }
  return true;
}
