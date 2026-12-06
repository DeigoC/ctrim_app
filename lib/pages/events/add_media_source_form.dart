import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher_string.dart';

import '../../src/localization/app_localizations.dart';
import 'add_media_drive_helpers.dart';
import 'add_media_drive_help.dart';

class AddMediaSourceForm extends StatelessWidget {
  const AddMediaSourceForm({
    super.key,
    required this.srcController,
    required this.thumbnailController,
    required this.srcFocusNode,
    required this.isVideo,
    required this.onSrcChanged,
    required this.onSrcTap,
    required this.onClearSrc,
    required this.onPasteSrc,
    required this.onClearThumbnail,
    this.showPasteField = true,
    this.showDriveHelpLinks = true,
    this.onUploadPhoto,
    this.onChooseExisting,
    this.onRevealPasteLink,
    this.pasteLinkCollapsed = false,
  });

  final TextEditingController srcController;
  final TextEditingController thumbnailController;
  final FocusNode srcFocusNode;
  final bool isVideo;
  final ValueChanged<String> onSrcChanged;
  final VoidCallback onSrcTap;
  final VoidCallback onClearSrc;
  final VoidCallback onPasteSrc;
  final VoidCallback onClearThumbnail;

  /// When false, hides the URL field (leader still on Upload / Choose existing).
  final bool showPasteField;

  /// Open Drive + Drive FAQ — only under the paste path.
  final bool showDriveHelpLinks;

  /// Web-only. Null hides the button (video mode, or upload is not configured).
  final VoidCallback? onUploadPhoto;
  final VoidCallback? onChooseExisting;

  /// When set with [pasteLinkCollapsed], shows a secondary "Paste a link" control.
  final VoidCallback? onRevealPasteLink;
  final bool pasteLinkCollapsed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final l10n = AppLocalizations.of(context)!;
    final bool canUpload = onUploadPhoto != null || onChooseExisting != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (canUpload) ...[
          Card(
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(
                  color: colorScheme.outline.withValues(alpha: 0.12)),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (onUploadPhoto != null)
                    FilledButton.icon(
                      onPressed: onUploadPhoto,
                      icon: const Icon(Icons.upload_outlined),
                      label: Text(l10n.addMediaUploadPhoto),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(double.infinity, 48),
                      ),
                    ),
                  if (onUploadPhoto != null && onChooseExisting != null)
                    const SizedBox(height: 8),
                  if (onChooseExisting != null)
                    OutlinedButton.icon(
                      onPressed: onChooseExisting,
                      icon: const Icon(Icons.photo_library_outlined),
                      label: Text(l10n.addMediaChooseExisting),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(double.infinity, 48),
                      ),
                    ),
                  if (pasteLinkCollapsed && onRevealPasteLink != null) ...[
                    const SizedBox(height: 4),
                    Align(
                      alignment: Alignment.center,
                      child: TextButton(
                        onPressed: onRevealPasteLink,
                        child: Text(l10n.addMediaPasteALink),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
        ],
        if (showPasteField) ...[
          Card(
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(
                  color: colorScheme.outline.withValues(alpha: 0.12)),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.link, color: colorScheme.primary),
                      const SizedBox(width: 8),
                      Text(
                        l10n.addMediaPasteALink,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: srcController,
                    focusNode: srcFocusNode,
                    onChanged: onSrcChanged,
                    onTap: onSrcTap,
                    decoration: InputDecoration(
                      hintText: l10n.addMediaUrlHint,
                      label: Text('${l10n.addMediaUrlLabel}*'),
                      border: const OutlineInputBorder(),
                      prefixIcon:
                          Icon(isVideo ? Icons.videocam : Icons.image),
                      suffixIcon: srcController.text.isNotEmpty
                          ? IconButton(
                              onPressed: onClearSrc,
                              icon: const Icon(Icons.clear),
                              tooltip: 'Clear URL',
                            )
                          : IconButton(
                              onPressed: onPasteSrc,
                              icon: const Icon(Icons.content_paste),
                              tooltip: 'Paste from clipboard',
                            ),
                    ),
                    keyboardType: TextInputType.url,
                    textInputAction: TextInputAction.done,
                  ),
                  const SizedBox(height: 8),
                  _AddMediaUrlValidationMessage(url: srcController.text),
                  if (showDriveHelpLinks) ...[
                    const SizedBox(height: 8),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton.icon(
                        onPressed: () => launchUrlString(
                          kGoogleDriveUrl,
                          mode: LaunchMode.externalApplication,
                        ),
                        icon: Icon(Icons.open_in_new,
                            size: 16, color: colorScheme.primary),
                        label: Text(
                          l10n.addMediaOpenGoogleDrive,
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: colorScheme.primary,
                          ),
                        ),
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          if (isVideo) ...[
            const SizedBox(height: 16),
            Card(
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(
                    color: colorScheme.outline.withValues(alpha: 0.12)),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: TextField(
                  controller: thumbnailController,
                  decoration: InputDecoration(
                    hintText: 'https://example.com/thumbnail.jpg',
                    label: const Text('Video Thumbnail URL (Optional)'),
                    border: const OutlineInputBorder(),
                    prefixIcon: const Icon(Icons.image),
                    suffixIcon: thumbnailController.text.isNotEmpty
                        ? IconButton(
                            onPressed: onClearThumbnail,
                            icon: const Icon(Icons.clear),
                            tooltip: 'Clear thumbnail URL',
                          )
                        : null,
                  ),
                  keyboardType: TextInputType.url,
                ),
              ),
            ),
          ],
        ],
      ],
    );
  }
}

class _AddMediaUrlValidationMessage extends StatelessWidget {
  const _AddMediaUrlValidationMessage({required this.url});

  final String url;

  @override
  Widget build(BuildContext context) {
    if (url.trim().isEmpty) return const SizedBox.shrink();

    final bool isValid = isValidMediaUrl(url);
    final bool isGoogleDrive = driveShareLinkRegExp.hasMatch(url);
    final colorScheme = Theme.of(context).colorScheme;

    if (isGoogleDrive) {
      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: colorScheme.primaryContainer.withValues(alpha: 0.45),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: colorScheme.primary.withValues(alpha: 0.25),
          ),
        ),
        child: Row(
          children: [
            Icon(Icons.info_outline, color: colorScheme.primary, size: 16),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Google Drive link detected — converted to a direct link when checked',
                style: TextStyle(
                  fontSize: 12,
                  color: colorScheme.onPrimaryContainer,
                ),
              ),
            ),
          ],
        ),
      );
    }

    if (!isValid) {
      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: colorScheme.errorContainer.withValues(alpha: 0.45),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: colorScheme.error.withValues(alpha: 0.25),
          ),
        ),
        child: Row(
          children: [
            Icon(Icons.error_outline, color: colorScheme.error, size: 16),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Enter a valid URL starting with https://',
                style: TextStyle(
                  fontSize: 12,
                  color: colorScheme.onErrorContainer,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return const SizedBox.shrink();
  }
}
