import 'package:flutter/foundation.dart';

import '../firebase/db_managers/everyone_db_manager.dart';
import '../firebase/db_managers/id_tracker.dart';
import '../firebase/db_managers/survey_request_db_manager.dart';
import '../firebase/db_managers/user_db_manager.dart';
import '../firebase/functions_manager.dart';
import '../models/user.dart';

/// Pure validation for linking a volunteer profile to an Auth / `everyone` identity.
String? validateAuthRelink({
  required String targetAuthID,
  required String currentUserId,
  required User? existingOwner,
}) {
  if (targetAuthID.trim().isEmpty) {
    return 'No account found for that email.';
  }
  if (existingOwner != null && existingOwner.id != currentUserId) {
    return 'That account is already linked to ${existingOwner.fullname}.';
  }
  return null;
}

/// Links / unlinks Firebase Auth (`everyone/{authID}`) on a volunteer `users` profile.
///
/// Link/reassign goes through the `link_user_auth` callable so creators and
/// cell-group leaders can link their placeholders and `IsPlaceholder` is
/// cleared server-side.
class UserAuthLinkService {
  UserAuthLinkService({
    UserDBManager? userDBManager,
    EveryoneDBManager? everyoneDBManager,
    CloudFunctionManager? cloudFunctionManager,
    IDTrackerDBManager? idTracker,
  })  : _userDBManager = userDBManager ?? UserDBManager(),
        _everyoneDBManager = everyoneDBManager ?? EveryoneDBManager(),
        _cloudFunctionManager = cloudFunctionManager ?? CloudFunctionManager(),
        _idTracker = idTracker ?? IDTrackerDBManager();

  final UserDBManager _userDBManager;
  final EveryoneDBManager _everyoneDBManager;
  final CloudFunctionManager _cloudFunctionManager;
  final IDTrackerDBManager _idTracker;

  /// Points [user] at [newAuthID], sets `isUser` on the new identity, and clears the old one.
  Future<User> linkAuth({
    required User user,
    required String newAuthID,
    required bool isLeader,
    bool isAreaAdmin = false,
    String actorAuthId = '',
    bool actorIsAreaAdmin = false,
  }) async {
    final authID = newAuthID.trim();
    final existingOwner = await _userDBManager.fetchUserByAuthID(authID);
    final error = validateAuthRelink(
      targetAuthID: authID,
      currentUserId: user.id,
      existingOwner: existingOwner,
    );
    if (error != null) {
      throw StateError(error);
    }

    if (user.authID == authID && !user.isPlaceholder) {
      await _everyoneDBManager.setAsUser(
        authID,
        isLeader: isLeader,
        isAreaAdmin: isAreaAdmin,
      );
      await _syncSurveyRecipientAuth(
        userId: user.id,
        authId: authID,
        actorAuthId: actorAuthId,
        actorIsAreaAdmin: actorIsAreaAdmin,
        grant: true,
      );
      return user;
    }

    final raw = await _cloudFunctionManager.linkUserAuth(
      userId: user.id,
      authId: authID,
      isLeader: isLeader,
      isAreaAdmin: isAreaAdmin,
    );
    await _idTracker.tryTouchLastUpdate(IDTrackerDBManager.usersDoc);
    final updated = _userFromLinkResult(user, raw);
    await _syncSurveyRecipientAuth(
      userId: updated.id,
      authId: updated.authID,
      actorAuthId: actorAuthId,
      actorIsAreaAdmin: actorIsAreaAdmin,
      grant: true,
    );
    return updated;
  }

  /// Clears Auth on [user] and clears `isUser` / `isLeader` on the previous `everyone` doc.
  ///
  /// Area-admin path (client rules). Re-marks the profile as a placeholder so it
  /// returns to the Auth-addressing queue.
  Future<User> unlinkAuth({required User user}) async {
    final oldAuthID = user.authID;
    if (oldAuthID.isEmpty) return user;

    final updated = copyUser(user, authID: '', isPlaceholder: true);
    await _userDBManager.updateUser(updated);
    await _everyoneDBManager.clearAsUser(oldAuthID);
    await _syncSurveyRecipientAuth(
      userId: user.id,
      authId: oldAuthID,
      actorAuthId: '',
      actorIsAreaAdmin: true,
      grant: false,
    );
    return updated;
  }

  Future<void> _syncSurveyRecipientAuth({
    required String userId,
    required String authId,
    required String actorAuthId,
    required bool actorIsAreaAdmin,
    required bool grant,
  }) async {
    if (authId.trim().isEmpty) return;
    try {
      final db = SurveyRequestDBManager();
      if (grant) {
        await db.grantRecipientAuth(
          userId: userId,
          authId: authId,
          actorAuthId: actorAuthId,
          actorIsAreaAdmin: actorIsAreaAdmin,
        );
      } else {
        await db.revokeRecipientAuth(userId: userId, authId: authId);
      }
    } catch (error, stack) {
      debugPrint('Survey recipient auth sync failed: $error\n$stack');
    }
  }

  User _userFromLinkResult(User previous, Map<String, dynamic> raw) {
    final id = (raw['Id'] as String?) ?? previous.id;
    final updated = User(
      id: id,
      forname: (raw['Forename'] as String?) ?? previous.forname,
      surname: (raw['Surname'] as String?) ?? previous.surname,
      imgSrc: (raw['ImgSrc'] as String?) ?? previous.imgSrc,
      location: (raw['Location'] as String?) ?? previous.location,
      isAreaAdmin: (raw['IsAreaAdmin'] as bool?) ?? previous.isAreaAdmin,
      isLeader: (raw['IsLeader'] as bool?) ?? previous.isLeader,
      authID: (raw['AuthID'] as String?) ?? '',
      tagIDs: _parseTags(raw['Tags']) ?? previous.tagIDs.toList(),
      createdByUserID:
          (raw['CreatedByUserID'] as String?) ?? previous.createdByUserID,
      isPlaceholder: (raw['IsPlaceholder'] as bool?) ?? false,
      showFullSurnameToGuests: (raw['ShowFullSurnameToGuests'] as bool?) ??
          previous.showFullSurnameToGuests,
    );
    if (previous.roles != null) updated.setRoles(previous.roles!.toList());
    if (previous.posts != null) updated.setPosts(previous.posts!.toList());
    return updated;
  }

  static List<String>? _parseTags(dynamic raw) {
    if (raw is! List) return null;
    return raw.map((e) => e.toString()).toList();
  }
}

/// Copies [user] with optional field overrides (keeps roles/posts).
User copyUser(
  User user, {
  String? authID,
  bool? isPlaceholder,
  String? forename,
  String? surname,
  String? imgSrc,
  String? location,
  bool? isAreaAdmin,
  bool? isLeader,
  List<String>? tagIDs,
  String? createdByUserID,
  String? status,
  bool? showFullSurnameToGuests,
}) {
  final copy = User(
    id: user.id,
    forname: forename ?? user.forname,
    surname: surname ?? user.surname,
    imgSrc: imgSrc ?? user.imgSrc,
    location: location ?? user.location,
    isAreaAdmin: isAreaAdmin ?? user.isAreaAdmin,
    isLeader: isLeader ?? user.isLeader,
    authID: authID ?? user.authID,
    tagIDs: tagIDs ?? user.tagIDs.toList(),
    createdByUserID: createdByUserID ?? user.createdByUserID,
    isPlaceholder: isPlaceholder ?? user.isPlaceholder,
    status: status ?? user.status,
    showFullSurnameToGuests:
        showFullSurnameToGuests ?? user.showFullSurnameToGuests,
  );
  if (user.roles != null) copy.setRoles(user.roles!.toList());
  if (user.posts != null) copy.setPosts(user.posts!.toList());
  return copy;
}
