import '../firebase/db_managers/user_db_manager.dart';
import '../models/user.dart';
import 'app_context.dart';

/// Resolves survey recipients from the session directory, then a direct read
/// for anyone still missing. Does not put the survey itself on [AppContext].
Future<Map<String, User>> lookupSurveyUsers({
  required AppContext appContext,
  required Iterable<String> ids,
  UserDBManager? userDb,
}) async {
  final db = userDb ?? UserDBManager();
  final resolved = <String, User>{};
  final missing = <String>[];
  final seen = <String>{};
  for (final id in ids) {
    final trimmed = id.trim();
    if (trimmed.isEmpty || !seen.add(trimmed)) continue;
    final local = appContext.userById(trimmed);
    if (local != null) {
      resolved[trimmed] = local;
    } else {
      missing.add(trimmed);
    }
  }
  if (missing.isEmpty) return resolved;

  final fetched = await Future.wait(missing.map((id) async {
    try {
      return await db.fetchUserIfExists(id);
    } catch (_) {
      return null;
    }
  }));
  for (final user in fetched) {
    if (user == null) continue;
    resolved[user.id] = user;
    if (appContext.userById(user.id) == null) {
      appContext.addOrUpdateUser(user);
    }
  }
  return resolved;
}
