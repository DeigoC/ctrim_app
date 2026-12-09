import 'dart:collection';

/// Drive folder ids for one person's in-app photos.
///
/// Stored at `shared_media/leader_folders/{userId}`. The user folder sits
/// under the Apps Script `FOLDER_ID` root; month folders nest under that.
/// Not loaded into [AppContext].
class LeaderMediaFolders {
  LeaderMediaFolders({
    required String userId,
    String userFolderId = '',
    Map<String, String> monthFolderIds = const {},
  })  : _userId = userId,
        _userFolderId = userFolderId.trim(),
        _monthFolderIds = _copyMonthMap(monthFolderIds);

  final String _userId;
  final String _userFolderId;
  final Map<String, String> _monthFolderIds;

  String get userId => _userId;

  /// Drive folder for this leader under the upload root. Empty until created.
  String get userFolderId => _userFolderId;

  bool get hasUserFolder => _userFolderId.isNotEmpty;

  /// `yyyy-mm` → Drive folder id. Missing keys mean that month was never used.
  Map<String, String> get monthFolderIds =>
      UnmodifiableMapView(_monthFolderIds);

  String? monthFolderId(String monthKey) {
    final id = _monthFolderIds[monthKey.trim()];
    if (id == null || id.isEmpty) return null;
    return id;
  }

  /// Month folder ids, newest `yyyy-mm` first.
  ///
  /// [preferredId] is moved to the front when it is set, so the folder just
  /// opened (usually this month) is listed before older months.
  List<String> monthFolderIdsNewestFirst({String? preferredId}) {
    final keys = _monthFolderIds.keys.toList()..sort((a, b) => b.compareTo(a));
    final ids = <String>[];
    for (final key in keys) {
      final id = monthFolderId(key);
      if (id == null || ids.contains(id)) continue;
      ids.add(id);
    }
    final preferred = preferredId?.trim() ?? '';
    if (preferred.isNotEmpty) {
      ids.remove(preferred);
      ids.insert(0, preferred);
    }
    return ids;
  }

  /// Calendar month key used as the Drive folder name and map key.
  static String monthKey([DateTime? when]) {
    final date = when ?? DateTime.now();
    final month = date.month.toString().padLeft(2, '0');
    return '${date.year}-$month';
  }

  LeaderMediaFolders withUserFolder(String folderId) {
    return LeaderMediaFolders(
      userId: _userId,
      userFolderId: folderId,
      monthFolderIds: _monthFolderIds,
    );
  }

  LeaderMediaFolders withMonthFolder({
    required String monthKey,
    required String folderId,
  }) {
    final next = Map<String, String>.from(_monthFolderIds);
    next[monthKey.trim()] = folderId.trim();
    return LeaderMediaFolders(
      userId: _userId,
      userFolderId: _userFolderId,
      monthFolderIds: next,
    );
  }

  factory LeaderMediaFolders.fromMap(String userId, Map<String, dynamic> data) {
    return LeaderMediaFolders(
      userId: userId,
      userFolderId: (data['UserFolderId'] as String?) ?? '',
      monthFolderIds: _parseMonthMap(data['MonthFolderIds']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'UserFolderId': _userFolderId,
      'MonthFolderIds': Map<String, String>.from(_monthFolderIds),
    };
  }

  static Map<String, String> _parseMonthMap(dynamic raw) {
    if (raw is! Map) return {};
    final parsed = <String, String>{};
    for (final entry in raw.entries) {
      final key = entry.key.toString().trim();
      final value = entry.value?.toString().trim() ?? '';
      if (key.isEmpty || value.isEmpty) continue;
      parsed[key] = value;
    }
    return parsed;
  }

  static Map<String, String> _copyMonthMap(Map<String, String> raw) {
    final copied = <String, String>{};
    for (final entry in raw.entries) {
      final key = entry.key.trim();
      final value = entry.value.trim();
      if (key.isEmpty || value.isEmpty) continue;
      copied[key] = value;
    }
    return copied;
  }
}
