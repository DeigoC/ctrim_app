import 'package:cloud_firestore/cloud_firestore.dart';

import '../../models/notification_schedule_check.dart';

class NotificationScheduleCheckDBManager {
  static final CollectionReference<Map<String, dynamic>> _ref =
      FirebaseFirestore.instance
          .collection('notification_schedule_checks')
          .withConverter<Map<String, dynamic>>(
            fromFirestore: (snap, _) => snap.data() ?? {},
            toFirestore: (data, _) => data,
          );

  Future<List<NotificationScheduleCheck>> fetchForAuth(
    final String authId,
  ) async {
    final snapshot = await _ref.where('AuthId', isEqualTo: authId).get();
    final checks = snapshot.docs
        .map((doc) => NotificationScheduleCheck.fromMap(doc.id, doc.data()))
        .toList();
    checks.sort((a, b) => b.sendAt.compareTo(a.sendAt));
    return checks;
  }

  Future<NotificationScheduleCheck?> fetchLatestForAuth(
    final String authId,
  ) async {
    final checks = await fetchForAuth(authId);
    if (checks.isEmpty) return null;
    for (final check in checks) {
      if (check.isPending) return check;
    }
    return checks.first;
  }

  Future<NotificationScheduleCheck> create(
    final NotificationScheduleCheck check,
  ) async {
    final docRef = _ref.doc();
    final stored = NotificationScheduleCheck(
      id: docRef.id,
      authId: check.authId,
      scheduleId: check.scheduleId,
      postId: check.postId,
      title: check.title,
      body: check.body,
      sendAt: check.sendAt,
    );
    await docRef.set(stored.toCreateJson());
    return stored;
  }

  Future<void> delete(final String id) async {
    await _ref.doc(id).delete();
  }
}
