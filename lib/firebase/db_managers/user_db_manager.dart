import 'package:cloud_firestore/cloud_firestore.dart';

import '../../models/user.dart';
import '../../models/user_activity_log.dart';
import '../../models/user_post_involvement.dart';
import '../../models/user_role_assignment.dart';
import 'id_tracker.dart';

class UserDBManager {
  static final CollectionReference _ref = FirebaseFirestore.instance
      .collection('users')
      .withConverter<User>(
          fromFirestore: (snap, _) => User.fromMap(snap.id, snap.data()!),
          toFirestore: (user, _) => user.toJson());
  static const String _supplemental = 'supplemental',
      _roles = 'roles',
      _posts = 'posts',
      _activity = 'activity';

  final IDTrackerDBManager _idTracker;

  UserDBManager({IDTrackerDBManager? idTracker})
      : _idTracker = idTracker ?? IDTrackerDBManager();

  Future<void> addUser(final User user) async {
    await _ref.doc(user.id).set(user);
    await _ref
        .doc(user.id)
        .collection(_supplemental)
        .doc(_roles)
        .set({_roles: []});
    await _ref
        .doc(user.id)
        .collection(_supplemental)
        .doc(_posts)
        .set({_posts: []});
    await _ref
        .doc(user.id)
        .collection(_supplemental)
        .doc(_activity)
        .set({'Logs': []});
    await _idTracker.tryTouchLastUpdate(IDTrackerDBManager.usersDoc);
  }

  Future<void> updateUser(final User user) async {
    await _ref.doc(user.id).update(user.toJson());
    await _idTracker.tryTouchLastUpdate(IDTrackerDBManager.usersDoc);
  }

  /// Placeholder creator name correction — field-scoped for firestore.rules.
  Future<void> updateUserNames({
    required String uid,
    required String forename,
    required String surname,
  }) async {
    await _ref.doc(uid).update({
      'Forename': forename,
      'Surname': surname,
    });
    await _idTracker.tryTouchLastUpdate(IDTrackerDBManager.usersDoc);
  }

  /// Self-serve profile photo update — only touches `ImgSrc`.
  Future<void> updateUserImgSrc(final String uid, final String imgSrc) async {
    await _ref.doc(uid).update({'ImgSrc': imgSrc});
    await _idTracker.tryTouchLastUpdate(IDTrackerDBManager.usersDoc);
  }

  /// Self-serve guest surname visibility — only touches `ShowFullSurnameToGuests`.
  Future<void> updateShowFullSurnameToGuests(
      final String uid, final bool value) async {
    await _ref.doc(uid).update({'ShowFullSurnameToGuests': value});
    await _idTracker.tryTouchLastUpdate(IDTrackerDBManager.usersDoc);
  }

  Future<List<User>> fetchAllUsers() async {
    final collection = await _ref.get();
    return List<User>.from(collection.docs.map((doc) => doc.data()).toList());
  }

  /// Guest directory: linked accounts only. Empty [AuthID] covers placeholders
  /// and legacy rows that never stored [IsPlaceholder].
  Future<List<User>> fetchGuestDirectoryUsers() async {
    final collection = await _ref.where('AuthID', isGreaterThan: '').get();
    return List<User>.from(collection.docs.map((doc) => doc.data()).toList());
  }

  /// Batch-get profiles by document id. Chunks to the Firestore `whereIn` cap.
  Future<List<User>> fetchUsersByIds(final Iterable<String> ids) async {
    final unique = <String>[];
    final seen = <String>{};
    for (final raw in ids) {
      final id = raw.trim();
      if (id.isEmpty || !seen.add(id)) continue;
      unique.add(id);
    }
    if (unique.isEmpty) return const [];

    const chunkSize = 30;
    final chunks = <List<String>>[];
    for (var i = 0; i < unique.length; i += chunkSize) {
      final end = i + chunkSize < unique.length ? i + chunkSize : unique.length;
      chunks.add(unique.sublist(i, end));
    }

    final snapshots = await Future.wait(chunks.map((chunk) {
      return _ref.where(FieldPath.documentId, whereIn: chunk).get();
    }));
    return List<User>.from([
      for (final snapshot in snapshots)
        for (final doc in snapshot.docs) doc.data(),
    ]);
  }

  Future<User> fetchUserByID(final String id) async {
    return await _ref.doc(id).get().then((value) => value.data() as User);
  }

  /// Null when the document is missing (unlike [fetchUserByID], which casts).
  Future<User?> fetchUserIfExists(final String id) async {
    final snap = await _ref.doc(id).get();
    if (!snap.exists) return null;
    return snap.data() as User?;
  }

  Future<User?> fetchUserByAuthID(final String authID) async {
    final results = await _ref.where('AuthID', isEqualTo: authID).get();
    if (results.docs.isNotEmpty) {
      return results.docs.first.data() as User;
    }
    return null;
  }

  // User roles (or tasks)
  // this tracks the posts that they have a specific role in as well as
  // the id (datetime) of the specific schedule item
  Future<List<UserRoleAssignment>> fetchUserRoles(final String uid) async {
    final doc = await _ref.doc(uid).collection(_supplemental).doc(_roles).get();
    final roleData = List<dynamic>.from(doc.data()![_roles]);
    return UserRoleAssignment.listFromFirestore(roleData);
  }

  // Role/post tracking: program role rows are synced by Cloud Function
  // sync_user_roles_on_program_write; clients still prune stale rows locally.
  Future<void> addUserRole(
      {required String uid,
      required String postID,
      required int roleID,
      required int millisecondStart,
      required int millisecondEnd,
      required String title}) async {
    final data = await fetchUserRoles(uid);
    data.add(UserRoleAssignment(
      postID: postID,
      roleID: roleID,
      start: DateTime.fromMillisecondsSinceEpoch(millisecondStart),
      end: DateTime.fromMillisecondsSinceEpoch(millisecondEnd),
      title: title,
    ));
    await _ref
        .doc(uid)
        .collection(_supplemental)
        .doc(_roles)
        .update({_roles: UserRoleAssignment.listToFirestore(data)});
  }

  Future<void> removeUserRole(final String uid, final int roleID) async {
    final data = await fetchUserRoles(uid);
    data.removeWhere((e) => e.roleID == roleID);
    await _ref
        .doc(uid)
        .collection(_supplemental)
        .doc(_roles)
        .update({_roles: UserRoleAssignment.listToFirestore(data)});
  }

  Future<void> removeUserPostRole(final String uid, final String postID) async {
    final data = await fetchUserRoles(uid);
    data.removeWhere((e) => e.postID == postID);
    await _ref
        .doc(uid)
        .collection(_supplemental)
        .doc(_roles)
        .update({_roles: UserRoleAssignment.listToFirestore(data)});
  }

  // User posts
  // this tracks the posts the user is tied with as either
  // an author or contributor
  Future<List<UserPostInvolvement>> fetchUserPosts(final String uid) async {
    final doc = await _ref.doc(uid).collection(_supplemental).doc(_posts).get();
    final postsData = List<dynamic>.from(doc.data()![_posts]);
    return UserPostInvolvement.listFromFirestore(postsData);
  }

  Future<void> addPostToUser(
      final String uid, final String postID, final String ownership) async {
    final data = await fetchUserPosts(uid);
    data.add(UserPostInvolvement(
        postID: postID, ownership: PostOwnership.fromString(ownership)));
    await _ref
        .doc(uid)
        .collection(_supplemental)
        .doc(_posts)
        .update({_posts: UserPostInvolvement.listToFirestore(data)});
  }

  Future<void> removePostFromUser(final String uid, final String postID) async {
    final data = await fetchUserPosts(uid);
    data.removeWhere((e) => e.postID == postID);
    await _ref
        .doc(uid)
        .collection(_supplemental)
        .doc(_posts)
        .update({_posts: UserPostInvolvement.listToFirestore(data)});
  }

  Future<void> updatePosts(final User user) async {
    await _ref.doc(user.id).collection(_supplemental).doc(_posts).update(
        {_posts: UserPostInvolvement.listToFirestore(user.posts!.toList())});
  }

  DocumentReference<Map<String, dynamic>> _activityRef(final String uid) {
    return _ref.doc(uid).collection(_supplemental).doc(_activity);
  }

  /// Guest-readable activity log. Missing docs are treated as empty.
  Future<UserActivityLog> fetchActivity(final String uid) async {
    final doc = await _activityRef(uid).get();
    final data = doc.data();
    if (!doc.exists || data == null) return UserActivityLog();
    return UserActivityLog.fromMap(data);
  }

  /// Prepends one activity row. Does not touch `id_tracker` users lastUpdate.
  /// Skips guest / empty actor ids. Callers should fail-soft around this.
  Future<void> addActivity({
    required String actorUserId,
    required String log,
    required String documentId,
    String title = '',
    String note = '',
    String parentId = '',
  }) async {
    if (actorUserId.isEmpty || actorUserId == '0') return;
    final activityRef = _activityRef(actorUserId);
    await FirebaseFirestore.instance.runTransaction((txn) async {
      final snap = await txn.get(activityRef);
      final existing = snap.exists && snap.data() != null
          ? UserActivityLog.fromMap(snap.data()!)
          : UserActivityLog();
      existing.add(
        log: log,
        documentId: documentId,
        ts: DateTime.now(),
        title: title,
        note: note,
        parentId: parentId,
      );
      txn.set(activityRef, existing.toJson());
    });
  }
}
