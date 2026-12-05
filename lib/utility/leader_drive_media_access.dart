import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../models/user.dart';
import 'app_context.dart';
import 'dialog_manager.dart';
import 'drive_upload_config.dart';
import 'leader_media_folder_service.dart';
import 'volunteer_role_helpers.dart';

/// Whether the signed-in person may use the per-leader Drive photo tree.
///
/// Needs the Apps Script dart-defines, a non-guest session, and cell-group
/// leadership. Non-leaders keep the shared month-folder picker.
class LeaderDriveMediaAccess {
  const LeaderDriveMediaAccess._();

  static bool isCellGroupLeader(AppContext appContext) {
    if (appContext.isCurrentUserGuest) return false;
    return CellGroupLeaderIndex.fromGroups(appContext.allCellGroups)
        .contains(appContext.currentUser);
  }

  /// Web upload/list buttons on Add image.
  static bool canUseLeaderUpload(AppContext appContext) {
    return kIsWeb &&
        DriveUploadConfig.isConfigured &&
        isCellGroupLeader(appContext);
  }

  /// Gallery **Choose from this month** for a leader's own month folder.
  static bool canUseLeaderMonthPicker(AppContext appContext) {
    return DriveUploadConfig.isConfigured && isCellGroupLeader(appContext);
  }
}

/// Ensures the leader's user folder (with a one-time prompt) and this month's
/// folder, then returns that month folder id. Returns null when the user
/// cancels folder creation.
///
/// Callers own any progress UI around the Drive / Firestore work.
Future<String?> ensureLeaderMonthFolderId({
  required BuildContext context,
  required User user,
  LeaderMediaFolderService? folders,
}) async {
  final service = folders ?? LeaderMediaFolderService();
  final existing = await service.fetch(user.id);
  if (!existing.hasUserFolder) {
    if (!context.mounted) return null;
    final create = await DialogManager.showConfirmationDialog(
      context: context,
      icon: Icons.create_new_folder_outlined,
      title: 'Create your photo folder',
      content:
          'Photos you upload stay in your own Drive folder, grouped by month. '
          'Other cell group leaders cannot see this folder.',
      confirmText: 'Create folder',
      cancelText: 'Not now',
    );
    if (!create) return null;
  }
  return service.ensureCurrentMonthFolderId(user);
}
