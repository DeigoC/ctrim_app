import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../models/user.dart';
import 'app_context.dart';
import 'dialog_manager.dart';
import 'drive_upload_config.dart';
import 'drive_upload_service.dart';
import 'leader_media_folder_service.dart';

/// How many month folders **Your photos** asks the script to list.
///
/// Newest first, so a photo from another post in a recent month still shows.
/// Older months stay in Drive; they are not deleted.
const int personalDriveListedMonthCap = 12;

/// True when a signed-in person should add images through their own Drive
/// folder. The post (cell group or service) does not matter — the folder is
/// theirs. Guests and builds without the Apps Script dart-defines stay on
/// paste / the shared month picker.
bool personalDrivePhotosEnabled({
  required bool driveConfigured,
  required bool isGuest,
  required String userId,
}) {
  return driveConfigured && !isGuest && userId.trim().isNotEmpty;
}

/// Whether the signed-in person may use their Drive photo folder.
class LeaderDriveMediaAccess {
  const LeaderDriveMediaAccess._();

  static bool canUsePersonalPhotoFolder(AppContext appContext) {
    return personalDrivePhotosEnabled(
      driveConfigured: DriveUploadConfig.isConfigured,
      isGuest: appContext.isCurrentUserGuest,
      userId: appContext.currentUser.id,
    );
  }

  /// Web upload/list buttons on Add image.
  static bool canUseLeaderUpload(AppContext appContext) {
    return kIsWeb && canUsePersonalPhotoFolder(appContext);
  }

  /// Gallery **Your photos** / **Upload photos** for this person's folder.
  static bool canUseLeaderMonthPicker(AppContext appContext) {
    return canUsePersonalPhotoFolder(appContext);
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
          'You can add them to any post, a write-up, a survey answer, or a journal. '
          'Other people cannot browse this folder.',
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

/// Photos in this person's month folders, newest first.
///
/// [currentMonthFolderId] is always included. Other stored months are listed
/// too, so a photo uploaded on one post can be chosen on another. A month
/// the script cannot list is skipped when another month succeeded.
Future<List<DriveExistingImage>> listPersonalDrivePhotos({
  required String currentMonthFolderId,
  required User user,
  LeaderMediaFolderService? folders,
  DriveUploadService? upload,
}) async {
  final service = folders ?? LeaderMediaFolderService();
  final client = upload ?? DriveUploadService();
  final record = await service.fetch(user.id);
  final ids = record
      .monthFolderIdsNewestFirst(preferredId: currentMonthFolderId)
      .take(personalDriveListedMonthCap)
      .toList();
  final current = currentMonthFolderId.trim();
  if (ids.isEmpty) {
    if (current.isEmpty) return const [];
    return client.listImages(folderId: current);
  }

  final merged = <DriveExistingImage>[];
  DriveUploadException? lastError;
  var anySuccess = false;
  for (final id in ids) {
    try {
      merged.addAll(await client.listImages(folderId: id));
      anySuccess = true;
    } on DriveUploadException catch (error) {
      lastError = error;
    }
  }
  if (!anySuccess && lastError != null) throw lastError;
  return mergeDriveExistingImages(merged);
}
