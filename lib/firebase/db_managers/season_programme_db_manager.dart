import 'package:cloud_firestore/cloud_firestore.dart';

import '../../models/season_programme.dart';

/// Season instances in `season_programmes/{id}`.
///
/// Config writes omit [SeasonProgramme.lastFillAt] and
/// [SeasonProgramme.lastError]. The scheduled function owns those stamps.
class SeasonProgrammeDBManager {
  static final CollectionReference<Map<String, dynamic>> _ref =
      FirebaseFirestore.instance
          .collection('season_programmes')
          .withConverter<Map<String, dynamic>>(
            fromFirestore: (snap, _) => snap.data() ?? {},
            toFirestore: (data, _) => data,
          );

  Future<SeasonProgramme?> fetch(final String id) async {
    final trimmed = id.trim();
    if (trimmed.isEmpty) return null;
    final snap = await _ref.doc(trimmed).get();
    final data = snap.data();
    if (!snap.exists || data == null) return null;
    return SeasonProgramme.fromMap(snap.id, data);
  }

  Future<List<SeasonProgramme>> fetchAll() async {
    final snapshot = await _ref.get();
    return _sorted(snapshot.docs);
  }

  /// Seasons whose end date is still [today] or later (`yyyy-MM-dd` compare).
  Future<List<SeasonProgramme>> fetchNotEnded(final DateTime today) async {
    final snapshot = await _ref
        .where(
          'EndDate',
          isGreaterThanOrEqualTo: SeasonProgrammeDates.format(today),
        )
        .get();
    return _sorted(snapshot.docs);
  }

  Future<List<SeasonProgramme>> fetchForLocation(
      final String locationId) async {
    final id = locationId.trim();
    if (id.isEmpty) return const [];
    final snapshot = await _ref.where('LocationId', isEqualTo: id).get();
    return _sorted(snapshot.docs);
  }

  Future<SeasonProgramme> create(final SeasonProgramme programme) async {
    final docRef = _ref.doc();
    final stored = SeasonProgramme(
      id: docRef.id,
      location: programme.location,
      locationId: programme.locationId,
      locationRootPostId: programme.locationRootPostId,
      title: programme.title,
      yearPostId: programme.yearPostId,
      seasonPostId: programme.seasonPostId,
      startDate: programme.startDate,
      endDate: programme.endDate,
      maintainerUserId: programme.maintainerUserId,
      lines: programme.lines.toList(),
    );
    await docRef.set(stored.toConfigJson());
    return stored;
  }

  /// Updates admin fields. Does not touch last-fill or last-error.
  ///
  /// Cleared root and season post ids are deleted so an old pointer cannot
  /// linger after `toConfigJson` omits them.
  Future<void> updateConfig(final SeasonProgramme programme) async {
    if (programme.id.isEmpty) {
      throw ArgumentError('Season programme id is required');
    }
    final data = Map<String, Object?>.from(programme.toConfigJson());
    if (programme.locationRootPostId == null) {
      data['LocationRootPostId'] = FieldValue.delete();
    }
    if (programme.seasonPostId == null) {
      data['SeasonPostId'] = FieldValue.delete();
    }
    await _ref.doc(programme.id).update(data);
  }

  Future<void> delete(final String id) async {
    final trimmed = id.trim();
    if (trimmed.isEmpty) return;
    await _ref.doc(trimmed).delete();
  }

  List<SeasonProgramme> _sorted(
    final List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
  ) {
    final programmes =
        docs.map((doc) => SeasonProgramme.fromMap(doc.id, doc.data())).toList();
    programmes.sort((a, b) {
      final locationCompare = a.location.compareTo(b.location);
      if (locationCompare != 0) return locationCompare;
      final aStart = a.startDate ?? DateTime(1);
      final bStart = b.startDate ?? DateTime(1);
      return aStart.compareTo(bStart);
    });
    return programmes;
  }
}
