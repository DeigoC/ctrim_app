import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../../models/survey_request.dart';
import '../../utility/survey_recipients.dart';

/// Private survey collection. Not part of the session store.
///
/// `survey_requests/{id}` is the request. Answer text is
/// `responses/{userId}`. `progress/{userId}` records started / submitted
/// without the written answers, so an area admin can see who replied while
/// sharing is off.
class SurveyRequestDBManager {
  static final CollectionReference<Map<String, dynamic>> _requests =
      FirebaseFirestore.instance
          .collection('survey_requests')
          .withConverter<Map<String, dynamic>>(
            fromFirestore: (snap, _) => snap.data() ?? {},
            toFirestore: (data, _) => data,
          );

  CollectionReference<Map<String, dynamic>> _responses(final String surveyId) {
    return FirebaseFirestore.instance
        .collection('survey_requests')
        .doc(surveyId)
        .collection('responses');
  }

  CollectionReference<Map<String, dynamic>> _progress(final String surveyId) {
    return FirebaseFirestore.instance
        .collection('survey_requests')
        .doc(surveyId)
        .collection('progress');
  }

  Future<SurveyRequest?> fetchById(final String id) async {
    final snap = await _requests.doc(id).get();
    if (!snap.exists) return null;
    return SurveyRequest.fromMap(snap.id, snap.data() ?? {});
  }

  /// Surveys whose denormalised managers include [managerAuthId].
  Future<List<SurveyRequest>> fetchManagedForCellGroup({
    required String cellGroupId,
    required String managerAuthId,
  }) async {
    if (cellGroupId.isEmpty || managerAuthId.isEmpty) return const [];
    final snapshot = await _requests
        .where('CellGroupId', isEqualTo: cellGroupId)
        .where('ManagerAuthIds', arrayContains: managerAuthId)
        .get();
    return _sorted(snapshot.docs);
  }

  /// Area-admin read of every survey for the group, including unshared ones.
  Future<List<SurveyRequest>> fetchAllForCellGroup(
    final String cellGroupId,
  ) async {
    if (cellGroupId.isEmpty) return const [];
    final snapshot =
        await _requests.where('CellGroupId', isEqualTo: cellGroupId).get();
    return _sorted(snapshot.docs);
  }

  /// Leaders who are not this group's managers. Sharing must be on.
  Future<List<SurveyRequest>> fetchSharedForCellGroup(
    final String cellGroupId,
  ) async {
    if (cellGroupId.isEmpty) return const [];
    final snapshot = await _requests
        .where('CellGroupId', isEqualTo: cellGroupId)
        .where('ShareReplies', isEqualTo: true)
        .get();
    return _sorted(snapshot.docs);
  }

  Future<List<SurveyRequest>> fetchAssignedToAuth(final String authId) async {
    if (authId.isEmpty) return const [];
    final snapshot =
        await _requests.where('RecipientAuthIds', arrayContains: authId).get();
    return _sorted(snapshot.docs);
  }

  /// Surveys this person manages in any cell group.
  Future<List<SurveyRequest>> fetchManagedForAuth(
    final String managerAuthId,
  ) async {
    if (managerAuthId.isEmpty) return const [];
    final snapshot = await _requests
        .where('ManagerAuthIds', arrayContains: managerAuthId)
        .get();
    return _sorted(snapshot.docs);
  }

  /// Area-admin read of every cell-group survey.
  Future<List<SurveyRequest>> fetchAllCellGroupSurveys() async {
    final snapshot = await _requests.get();
    return _sorted(snapshot.docs);
  }

  /// Shared surveys a Leader may review across groups.
  Future<List<SurveyRequest>> fetchAllShared() async {
    final snapshot =
        await _requests.where('ShareReplies', isEqualTo: true).get();
    return _sorted(snapshot.docs);
  }

  Future<SurveyRequest> create(final SurveyRequest survey) async {
    final doc = _requests.doc();
    final data = survey.toJson();
    data['CreatedAt'] = FieldValue.serverTimestamp();
    data['UpdatedAt'] = FieldValue.serverTimestamp();
    await doc.set(data);
    final stored = await fetchById(doc.id);
    if (stored != null) return stored;
    return SurveyRequest(
      id: doc.id,
      origin: survey.origin,
      cellGroupId: survey.cellGroupId,
      title: survey.title,
      description: survey.description,
      questions: survey.questions.toList(),
      recipientIds: survey.recipientIds.toList(),
      recipientAuthIds: survey.recipientAuthIds.toList(),
      postIds: survey.postIds.toList(),
      dueDate: survey.dueDate,
      shareReplies: survey.shareReplies,
      shareWithMembers: survey.shareWithMembers,
      allowResubmit: survey.allowResubmit,
      unlockedAt: survey.unlockedAt,
      managerAuthIds: survey.managerAuthIds.toList(),
      createdByUserId: survey.createdByUserId,
    );
  }

  Future<void> update(
    final SurveyRequest survey, {
    bool stampUnlock = false,
  }) async {
    final data = survey.toJson();
    data.remove('CreatedAt');
    data['UpdatedAt'] = FieldValue.serverTimestamp();
    if (survey.dueDate == null) data['DueDate'] = FieldValue.delete();
    if (stampUnlock) {
      data['UnlockedAt'] = FieldValue.serverTimestamp();
    } else if (survey.unlockedAt == null) {
      data.remove('UnlockedAt');
    }
    await _requests.doc(survey.id).update(data);
  }

  Future<void> setShareReplies({
    required String surveyId,
    required bool shareReplies,
    required List<String> leaderAuthIds,
  }) async {
    await _requests.doc(surveyId).update({
      'ShareReplies': shareReplies,
      'ManagerAuthIds': leaderAuthIds,
      'UpdatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> setShareWithMembers({
    required String surveyId,
    required bool shareWithMembers,
    required List<String> leaderAuthIds,
  }) async {
    await _requests.doc(surveyId).update({
      'ShareWithMembers': shareWithMembers,
      'ManagerAuthIds': leaderAuthIds,
      'UpdatedAt': FieldValue.serverTimestamp(),
    });
  }

  CollectionReference<Map<String, dynamic>> _submittedAuth(
    final String surveyId,
  ) {
    return FirebaseFirestore.instance
        .collection('survey_requests')
        .doc(surveyId)
        .collection('submitted_auth');
  }

  /// Maps this account to its user id after a submit, so rules can check that
  /// the reader has submitted once. Unlock keeps the mark.
  Future<void> markSubmittedAuth({
    required String surveyId,
    required String userId,
    required String authId,
  }) async {
    final trimmedSurvey = surveyId.trim();
    final trimmedUser = userId.trim();
    final trimmedAuth = authId.trim();
    if (trimmedSurvey.isEmpty || trimmedUser.isEmpty || trimmedAuth.isEmpty) {
      return;
    }
    await _submittedAuth(trimmedSurvey).doc(trimmedAuth).set({
      'UserId': trimmedUser,
      'SubmittedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> updateManagerAuthIds({
    required String surveyId,
    required List<String> leaderAuthIds,
  }) async {
    await _requests.doc(surveyId).update({
      'ManagerAuthIds': leaderAuthIds,
      'UpdatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> updateRecipientAuthIds({
    required String surveyId,
    required List<String> recipientAuthIds,
  }) async {
    await _requests.doc(surveyId).update({
      'RecipientAuthIds': recipientAuthIds,
      'UpdatedAt': FieldValue.serverTimestamp(),
    });
  }

  /// Area-admin path after the group's leaders change. One query for the group.
  Future<void> syncManagerAuthIdsForGroup({
    required String cellGroupId,
    required List<String> leaderAuthIds,
  }) async {
    final surveys = await fetchAllForCellGroup(cellGroupId);
    for (final survey in surveys) {
      if (sameStringSet(survey.managerAuthIds, leaderAuthIds)) continue;
      try {
        await updateManagerAuthIds(
          surveyId: survey.id,
          leaderAuthIds: leaderAuthIds,
        );
      } catch (error, stack) {
        debugPrint(
            'Survey manager sync failed for ${survey.id}: $error\n$stack');
      }
    }
  }

  Future<void> deleteSurvey(final SurveyRequest survey) async {
    final ids = survey.recipientIds;
    for (var start = 0; start < ids.length; start += 200) {
      final batch = FirebaseFirestore.instance.batch();
      final slice = ids.skip(start).take(200);
      for (final userId in slice) {
        batch.delete(_responses(survey.id).doc(userId));
        batch.delete(_progress(survey.id).doc(userId));
      }
      await batch.commit();
    }
    final authIds = survey.recipientAuthIds;
    for (var start = 0; start < authIds.length; start += 200) {
      final batch = FirebaseFirestore.instance.batch();
      final slice = authIds.skip(start).take(200);
      for (final authId in slice) {
        batch.delete(_submittedAuth(survey.id).doc(authId));
      }
      await batch.commit();
    }
    await _requests.doc(survey.id).delete();
  }

  Future<SurveyResponse?> fetchResponse({
    required String surveyId,
    required String userId,
  }) async {
    if (surveyId.isEmpty || userId.isEmpty) return null;
    final snap = await _responses(surveyId).doc(userId).get();
    if (!snap.exists) return null;
    return SurveyResponse.fromMap(userId, snap.data() ?? {});
  }

  Future<SurveyProgress?> fetchProgress({
    required String surveyId,
    required String userId,
  }) async {
    if (surveyId.isEmpty || userId.isEmpty) return null;
    final snap = await _progress(surveyId).doc(userId).get();
    if (!snap.exists) return null;
    return SurveyProgress.fromMap(userId, snap.data() ?? {});
  }

  Future<void> saveDraft({
    required String surveyId,
    required String userId,
    required List<SurveyAnswer> answers,
  }) async {
    final batch = FirebaseFirestore.instance.batch();
    // Merge keeps any existing SubmittedAt. While the survey is unlocked,
    // rules allow that unchanged stamp so a later submit can refresh it.
    batch.set(
      _responses(surveyId).doc(userId),
      {
        'Answers': answers.map((answer) => answer.toJson()).toList(),
        'UpdatedAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );
    batch.set(
      _progress(surveyId).doc(userId),
      {'UpdatedAt': FieldValue.serverTimestamp()},
      SetOptions(merge: true),
    );
    await batch.commit();
  }

  Future<void> submit({
    required String surveyId,
    required String userId,
    required List<SurveyAnswer> answers,
  }) async {
    final stamp = FieldValue.serverTimestamp();
    final batch = FirebaseFirestore.instance.batch();
    batch.set(
      _responses(surveyId).doc(userId),
      {
        'Answers': answers.map((answer) => answer.toJson()).toList(),
        'SubmittedAt': stamp,
        'UpdatedAt': stamp,
      },
      SetOptions(merge: true),
    );
    batch.set(
      _progress(surveyId).doc(userId),
      {
        'SubmittedAt': stamp,
        'UpdatedAt': stamp,
      },
      SetOptions(merge: true),
    );
    await batch.commit();
  }

  /// Adds [authId] to surveys that list [userId], so Personal can find them
  /// after a placeholder is linked.
  Future<void> grantRecipientAuth({
    required String userId,
    required String authId,
    required String actorAuthId,
    required bool actorIsAreaAdmin,
  }) async {
    final trimmedUser = userId.trim();
    final trimmedAuth = authId.trim();
    if (trimmedUser.isEmpty || trimmedAuth.isEmpty) return;

    final QuerySnapshot<Map<String, dynamic>> snapshot;
    if (actorIsAreaAdmin) {
      snapshot = await _requests
          .where('RecipientIds', arrayContains: trimmedUser)
          .get();
    } else {
      if (actorAuthId.trim().isEmpty) return;
      snapshot = await _requests
          .where('ManagerAuthIds', arrayContains: actorAuthId.trim())
          .get();
    }

    for (final doc in snapshot.docs) {
      final data = doc.data();
      final recipients = _stringList(data['RecipientIds']);
      if (!actorIsAreaAdmin && !recipients.contains(trimmedUser)) continue;
      final authIds = _stringList(data['RecipientAuthIds']);
      if (authIds.contains(trimmedAuth)) continue;
      await doc.reference.update({
        'RecipientAuthIds': FieldValue.arrayUnion([trimmedAuth]),
        'UpdatedAt': FieldValue.serverTimestamp(),
      });
    }
  }

  /// Drops [authId] from surveys that still list [userId]. Area-admin unlink.
  Future<void> revokeRecipientAuth({
    required String userId,
    required String authId,
  }) async {
    final trimmedUser = userId.trim();
    final trimmedAuth = authId.trim();
    if (trimmedUser.isEmpty || trimmedAuth.isEmpty) return;
    final snapshot =
        await _requests.where('RecipientIds', arrayContains: trimmedUser).get();
    for (final doc in snapshot.docs) {
      final authIds = _stringList(doc.data()['RecipientAuthIds']);
      if (!authIds.contains(trimmedAuth)) continue;
      await doc.reference.update({
        'RecipientAuthIds': FieldValue.arrayRemove([trimmedAuth]),
        'UpdatedAt': FieldValue.serverTimestamp(),
      });
    }
  }

  List<SurveyRequest> _sorted(
    final List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
  ) {
    final surveys = docs
        .map((doc) => SurveyRequest.fromMap(doc.id, doc.data()))
        .where((survey) => survey.isCellGroupOrigin)
        .toList();
    surveys.sort(compareSurveyRequests);
    return surveys;
  }

  List<String> _stringList(final dynamic raw) {
    if (raw is! List) return const [];
    return raw
        .map((entry) => entry.toString())
        .where((id) => id.isNotEmpty)
        .toList();
  }
}
