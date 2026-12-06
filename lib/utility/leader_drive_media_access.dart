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
/// cancels folder creation or the Drive / Firestore step fails (errors are
/// shown in the progress dialog).
Future<String?> ensureLeaderMonthFolderId({
  required BuildContext context,
  required User user,
  LeaderMediaFolderService? folders,
}) async {
  final service = folders ?? LeaderMediaFolderService();
  final existing = await service.fetch(user.id);
  final creatingUserFolder = !existing.hasUserFolder;
  if (creatingUserFolder) {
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

  if (!context.mounted) return null;
  String? monthFolderId;
  final ok = await DialogManager.runWithProgressDialog(
    context: context,
    title: creatingUserFolder
        ? 'Creating your photo folder'
        : 'Opening your photos',
    subtitle: creatingUserFolder
        ? 'Setting up your Drive folder…'
        : 'Preparing this month’s folder…',
    errorTitle: 'Could not open your photo folder',
    action: () async {
      monthFolderId = await service.ensureCurrentMonthFolderId(user);
    },
  );
  if (!ok) return null;
  return monthFolderId;
}
