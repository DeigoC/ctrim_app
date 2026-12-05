import '../firebase/db_managers/leader_media_folders_db_manager.dart';
import '../models/leader_media_folders.dart';
import '../models/user.dart';
import 'drive_upload_service.dart';

/// Creates and resolves the Drive folder tree for one cell-group leader.
///
/// Tree: upload root / {user folder} / {yyyy-mm}. Ids live in
/// `shared_media/leader_folders/items/{userId}` — not on [User] or event heads.
class LeaderMediaFolderService {
  LeaderMediaFolderService({
    DriveUploadService? upload,
    LeaderMediaFoldersDBManager? db,
  })  : _upload = upload ?? DriveUploadService(),
        _db = db ?? LeaderMediaFoldersDBManager();

  final DriveUploadService _upload;
  final LeaderMediaFoldersDBManager _db;

  /// Drive folder name for a new user folder (ids stay in Firestore).
  static String userFolderName(User user) {
    final name = user.fullname.trim();
    if (name.isEmpty) return 'Leader ${user.id}';
    return '$name (${user.id})';
  }

  Future<LeaderMediaFolders> fetch(String userId) => _db.fetch(userId);

  /// Creates the user folder under the upload root when missing.
  Future<LeaderMediaFolders> ensureUserFolder(User user) async {
    final existing = await _db.fetch(user.id);
    if (existing.hasUserFolder) return existing;
    final created = await _upload.ensureFolder(
      name: userFolderName(user),
    );
    final next = existing.withUserFolder(created.folderId);
    await _db.save(next);
    return next;
  }

  /// Ensures the user folder and this calendar month's folder exist.
  ///
  /// Returns the month folder id used for upload and list.
  Future<String> ensureCurrentMonthFolderId(
    User user, {
    DateTime? when,
  }) async {
    final month = LeaderMediaFolders.monthKey(when);
    var record = await ensureUserFolder(user);
    final existingMonth = record.monthFolderId(month);
    if (existingMonth != null) return existingMonth;

    final created = await _upload.ensureFolder(
      name: month,
      parentFolderId: record.userFolderId,
    );
    record = record.withMonthFolder(
      monthKey: month,
      folderId: created.folderId,
    );
    await _db.save(record);
    return created.folderId;
  }
}
