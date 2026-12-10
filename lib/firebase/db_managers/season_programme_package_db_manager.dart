import 'package:cloud_firestore/cloud_firestore.dart';

import '../../models/season_programme.dart';

/// Location default packages in `season_programme_packages/{locationId}`.
///
/// Not part of the session store. The admin page loads them.
class SeasonProgrammePackageDBManager {
  static final CollectionReference<Map<String, dynamic>> _ref =
      FirebaseFirestore.instance
          .collection('season_programme_packages')
          .withConverter<Map<String, dynamic>>(
            fromFirestore: (snap, _) => snap.data() ?? {},
            toFirestore: (data, _) => data,
          );

  Future<List<SeasonProgrammePackage>> fetchAll() async {
    final snapshot = await _ref.get();
    final packages = snapshot.docs
        .map((doc) => SeasonProgrammePackage.fromMap(doc.id, doc.data()))
        .toList();
    packages.sort((a, b) => a.location.compareTo(b.location));
    return packages;
  }

  Future<SeasonProgrammePackage?> fetch(final String locationId) async {
    final id = locationId.trim();
    if (id.isEmpty) return null;
    final snap = await _ref.doc(id).get();
    final data = snap.data();
    if (!snap.exists || data == null) return null;
    return SeasonProgrammePackage.fromMap(snap.id, data);
  }

  /// Replaces the package document. There are no function-owned stamps.
  Future<void> save(final SeasonProgrammePackage package) async {
    if (package.id.isEmpty) {
      throw ArgumentError('Season programme package id is required');
    }
    await _ref.doc(package.id).set(package.toJson());
  }

  Future<void> delete(final String locationId) async {
    final id = locationId.trim();
    if (id.isEmpty) return;
    await _ref.doc(id).delete();
  }
}
