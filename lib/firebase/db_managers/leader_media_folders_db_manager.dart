import 'package:cloud_firestore/cloud_firestore.dart';

import '../../models/leader_media_folders.dart';

/// Per-leader Drive folder ids at `shared_media/leader_folders/{userId}`.
///
/// Not loaded at startup. Add image / Choose existing read and write when a
/// cell-group leader creates or uses their folder.
class LeaderMediaFoldersDBManager {
  static final CollectionReference<Map<String, dynamic>> _ref =
      FirebaseFirestore.instance
          .collection('shared_media')
          .doc('leader_folders')
          .collection('items')
          .withConverter<Map<String, dynamic>>(
            fromFirestore: (snap, _) => snap.data() ?? {},
            toFirestore: (data, _) => data,
          );

  /// Path used in firestore.rules. Kept as a collection under a parent doc
  /// so `shared_media/folders` stays a sibling document.
  ///
  /// Actual documents: `shared_media/leader_folders/items/{userId}`.
  static const String parentDocumentId = 'leader_folders';

  Future<LeaderMediaFolders> fetch(String userId) async {
    final id = userId.trim();
    if (id.isEmpty) {
      return LeaderMediaFolders(userId: '');
    }
    final snap = await _ref.doc(id).get();
    final data = snap.data();
    if (!snap.exists || data == null) {
      return LeaderMediaFolders(userId: id);
    }
    return LeaderMediaFolders.fromMap(id, data);
  }

  Future<void> save(LeaderMediaFolders folders) async {
    final id = folders.userId.trim();
    if (id.isEmpty) {
      throw ArgumentError('Leader media folders need a user id.');
    }
    await _ref.doc(id).set(folders.toJson());
  }
}
