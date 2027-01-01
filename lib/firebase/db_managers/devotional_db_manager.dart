import 'package:cloud_firestore/cloud_firestore.dart';

import '../../models/devotional_journal.dart';
import '../../models/devotional_plan.dart';
import '../../utility/devotional_journal_template.dart';
import '../../utility/devotional_london_date.dart';

/// Church reading plan and private journals. Not part of the session store.
///
/// Plan: `devotional_plan/church` and `devotional_days/{date}`.
/// Member opt-in: `devotional_members/{userId}`.
/// Note text: `journals/{date}`. Started / submitted: `progress/{date}`.
class DevotionalDBManager {
  static const String planCollection = 'devotional_plan';
  static const String planDocId = 'church';
  static const String daysCollection = 'devotional_days';
  static const String membersCollection = 'devotional_members';

  static final CollectionReference<Map<String, dynamic>> _plan =
      FirebaseFirestore.instance
          .collection(planCollection)
          .withConverter<Map<String, dynamic>>(
            fromFirestore: (snap, _) => snap.data() ?? {},
            toFirestore: (data, _) => data,
          );

  static final CollectionReference<Map<String, dynamic>> _days =
      FirebaseFirestore.instance
          .collection(daysCollection)
          .withConverter<Map<String, dynamic>>(
            fromFirestore: (snap, _) => snap.data() ?? {},
            toFirestore: (data, _) => data,
          );

  static final CollectionReference<Map<String, dynamic>> _members =
      FirebaseFirestore.instance
          .collection(membersCollection)
          .withConverter<Map<String, dynamic>>(
            fromFirestore: (snap, _) => snap.data() ?? {},
            toFirestore: (data, _) => data,
          );

  CollectionReference<Map<String, dynamic>> _journals(final String userId) {
    return _members.doc(userId).collection('journals');
  }

  CollectionReference<Map<String, dynamic>> _progress(final String userId) {
    return _members.doc(userId).collection('progress');
  }

  Future<DevotionalPlan?> fetchPlan() async {
    final snap = await _plan.doc(planDocId).get();
    if (!snap.exists) return null;
    final plan = DevotionalPlan.fromMap(snap.data() ?? {});
    return plan.hasStart ? plan : null;
  }

  Future<DevotionalDay?> fetchDay(final String date) async {
    if (DevotionalLondonDate.parseIso(date) == null) return null;
    final snap = await _days.doc(date).get();
    if (!snap.exists) return null;
    return DevotionalDay.fromMap(snap.id, snap.data() ?? {});
  }

  Future<Map<String, DevotionalDay>> fetchDays(
      final Iterable<String> dates) async {
    final result = <String, DevotionalDay>{};
    await Future.wait(dates.map((date) async {
      final day = await fetchDay(date);
      if (day != null) result[date] = day;
    }));
    return result;
  }

  Future<DevotionalMember?> fetchMember(final String userId) async {
    if (userId.isEmpty) return null;
    final snap = await _members.doc(userId).get();
    if (!snap.exists) return null;
    return DevotionalMember.fromMap(snap.id, snap.data() ?? {});
  }

  Future<DevotionalJournalEntry?> fetchJournal({
    required String userId,
    required String date,
  }) async {
    if (userId.isEmpty || DevotionalLondonDate.parseIso(date) == null) {
      return null;
    }
    final snap = await _journals(userId).doc(date).get();
    if (!snap.exists) return null;
    return DevotionalJournalEntry.fromMap(snap.id, snap.data() ?? {});
  }

  Future<DevotionalProgress?> fetchProgress({
    required String userId,
    required String date,
  }) async {
    if (userId.isEmpty || DevotionalLondonDate.parseIso(date) == null) {
      return null;
    }
    final snap = await _progress(userId).doc(date).get();
    if (!snap.exists) return null;
    return DevotionalProgress.fromMap(snap.id, snap.data() ?? {});
  }

  Future<Map<String, DevotionalProgress>> fetchProgressForDates({
    required String userId,
    required Iterable<String> dates,
  }) async {
    final result = <String, DevotionalProgress>{};
    await Future.wait(dates.map((date) async {
      final row = await fetchProgress(userId: userId, date: date);
      if (row != null) result[date] = row;
    }));
    return result;
  }

  /// Signed-in list of started / submitted days. No note text.
  Future<Map<String, DevotionalProgress>> fetchProgressInWindow({
    required String userId,
    required Iterable<String> dates,
  }) async {
    if (userId.isEmpty) return {};
    final wanted = dates.toSet();
    final snap = await _progress(userId).get();
    final result = <String, DevotionalProgress>{};
    for (final doc in snap.docs) {
      if (!wanted.contains(doc.id)) continue;
      result[doc.id] = DevotionalProgress.fromMap(doc.id, doc.data());
    }
    return result;
  }

  Future<void> saveDraft({
    required String userId,
    required String date,
    required List<dynamic> body,
  }) async {
    _requireLateWindow(date);
    final existing = await fetchJournal(userId: userId, date: date);
    if (existing?.submitted == true) {
      throw StateError('This day is already submitted');
    }
    final chapter = (await fetchDay(date))?.reference ?? '';
    final batch = FirebaseFirestore.instance.batch();
    batch.set(_journals(userId).doc(date), {
      'Date': date,
      'Body': body.isEmpty
          ? DevotionalJournalTemplate.defaultJson(date: date, chapter: chapter)
          : body,
      'UpdatedAt': FieldValue.serverTimestamp(),
    });
    final progress = await fetchProgress(userId: userId, date: date);
    if (progress == null) {
      batch.set(_progress(userId).doc(date), {
        'Date': date,
        'StartedAt': FieldValue.serverTimestamp(),
        'UpdatedAt': FieldValue.serverTimestamp(),
      });
    } else {
      batch.set(
        _progress(userId).doc(date),
        {
          'Date': date,
          'UpdatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );
    }
    await batch.commit();
  }

  Future<void> submit({
    required String userId,
    required String date,
    required List<dynamic> body,
  }) async {
    _requireLateWindow(date);
    final existing = await fetchJournal(userId: userId, date: date);
    if (existing?.submitted == true) {
      throw StateError('This day is already submitted');
    }
    final chapter = (await fetchDay(date))?.reference ?? '';
    if (!DevotionalJournalTemplate.differsFromDefault(
      body,
      date: date,
      chapter: chapter,
    )) {
      throw StateError('Write in the journal before submitting');
    }
    final stamp = FieldValue.serverTimestamp();
    final batch = FirebaseFirestore.instance.batch();
    batch.set(_journals(userId).doc(date), {
      'Date': date,
      'Body': body,
      'UpdatedAt': stamp,
      'SubmittedAt': stamp,
    });
    final progress = await fetchProgress(userId: userId, date: date);
    if (progress == null) {
      batch.set(_progress(userId).doc(date), {
        'Date': date,
        'StartedAt': stamp,
        'UpdatedAt': stamp,
        'SubmittedAt': stamp,
      });
    } else {
      batch.set(
        _progress(userId).doc(date),
        {
          'Date': date,
          'UpdatedAt': stamp,
          'SubmittedAt': stamp,
        },
        SetOptions(merge: true),
      );
    }
    await batch.commit();
  }

  static void _requireLateWindow(final String date) {
    if (!DevotionalLondonDate.inLateWindow(date)) {
      throw StateError('That day is outside the journal week');
    }
  }
}
