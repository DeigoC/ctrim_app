import 'package:flutter/material.dart';

import '../models/user.dart';
import '../src/localization/app_localizations.dart';
import 'dialog_manager.dart';
import 'drive_upload_policy.dart';
import 'drive_upload_service.dart';
import 'leader_drive_media_access.dart';

/// Picks one device photo, stores it in this person's month folder, and
/// returns the script `lh3` URL. Null when the user cancels or a step fails
/// (errors are shown).
Future<String?> uploadPersonalDrivePhoto({
  required BuildContext context,
  required User user,
  DriveUploadService? upload,
}) async {
  final client = upload ?? DriveUploadService();
  final l10n = AppLocalizations.of(context);

  final PickedDriveImage? picked;
  try {
    picked = await client.pickImage();
  } on DriveUploadException catch (error) {
    if (!context.mounted) return null;
    await DialogManager.showAlertDialog(
      context: context,
      title:
          l10n?.personalDriveCouldNotOpenPhoto ?? 'Could not open that photo',
      content: error.message,
      isError: true,
    );
    return null;
  }
  if (picked == null || !context.mounted) return null;
  final image = picked;
  final action = DriveUploadPolicy.actionForSize(image.bytes.length);

  if (action == DriveUploadAction.reject) {
    await DialogManager.showAlertDialog(
      context: context,
      title: l10n?.personalDrivePhotoTooLargeTitle ?? 'Photo is too large',
      content: l10n?.personalDrivePhotoTooLargeBody ??
          'This photo is over 15 MB. Choose a smaller one.',
      isError: true,
    );
    return null;
  }

  final String? monthFolderId;
  try {
    monthFolderId = await ensureLeaderMonthFolderId(
      context: context,
      user: user,
    );
  } on DriveUploadException catch (error) {
    if (!context.mounted) return null;
    await DialogManager.showAlertDialog(
      context: context,
      title: l10n?.personalDriveCouldNotOpenFolder ??
          'Could not open your photo folder',
      content: error.message,
      isError: true,
    );
    return null;
  }
  if (monthFolderId == null || !context.mounted) return null;
  final folderId = monthFolderId;

  final compress = action == DriveUploadAction.compress;
  final total = compress ? 2 : 1;
  String? uploadedUrl;
  final ok = await DialogManager.runWithSteppedProgressDialog(
    context: context,
    title: l10n?.addMediaUploadPhoto ?? 'Upload photo',
    initialMessage: compress
        ? (l10n?.personalDriveCompressing ?? 'Compressing…')
        : (l10n?.personalDriveUploading ?? 'Uploading…'),
    errorTitle: l10n?.personalDriveUploadFailed ?? 'Upload failed',
    action: (onProgress) async {
      onProgress(
        completed: 0,
        total: total,
        message: compress
            ? (l10n?.personalDriveCompressing ?? 'Compressing…')
            : (l10n?.personalDriveUploading ?? 'Uploading…'),
      );
      final prepared = await client.prepareImage(image);
      if (compress) {
        onProgress(
          completed: 1,
          total: total,
          message: l10n?.personalDriveUploading ?? 'Uploading…',
        );
      }
      final uploaded = await client.upload(
        prepared,
        folderId: folderId,
      );
      uploadedUrl = uploaded.url;
      onProgress(
        completed: total,
        total: total,
        message: l10n?.personalDriveUploadDone ?? 'Done',
      );
    },
  );
  if (!ok || uploadedUrl == null) return null;
  return uploadedUrl;
}

/// Ensures this person's folder and lists recent photos.
///
/// Returns null when folder creation is cancelled or listing fails.
/// An empty list means the folder opened and has no photos yet.
Future<List<DriveExistingImage>?> loadPersonalDrivePhotosForPicker({
  required BuildContext context,
  required User user,
  DriveUploadService? upload,
}) async {
  final client = upload ?? DriveUploadService();
  final l10n = AppLocalizations.of(context);

  final String? monthFolderId;
  try {
    monthFolderId = await ensureLeaderMonthFolderId(
      context: context,
      user: user,
    );
  } on DriveUploadException catch (error) {
    if (!context.mounted) return null;
    await DialogManager.showAlertDialog(
      context: context,
      title: l10n?.personalDriveCouldNotOpenFolder ??
          'Could not open your photo folder',
      content: error.message,
      isError: true,
    );
    return null;
  }
  if (monthFolderId == null || !context.mounted) return null;
  final folderId = monthFolderId;

  List<DriveExistingImage>? images;
  final ok = await DialogManager.runWithProgressDialog(
    context: context,
    title: l10n?.addMediaChooseExisting ?? 'Choose existing',
    subtitle: l10n?.personalDriveLoadingPhotos ?? 'Loading photos…',
    errorTitle:
        l10n?.personalDriveCouldNotLoadPhotos ?? 'Could not load photos',
    action: () async {
      images = await listPersonalDrivePhotos(
        currentMonthFolderId: folderId,
        user: user,
        upload: client,
      );
    },
  );
  if (!ok || !context.mounted) return null;
  return images ?? const <DriveExistingImage>[];
}
