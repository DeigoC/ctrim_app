import 'package:flutter/material.dart';

import '../../utility/drive_upload_service.dart';
import '../../widgets/common/action_sheet.dart';

/// Returns the public URL of the photo the user taps, or null if they dismiss.
Future<String?> showDriveExistingPhotoSheet({
  required BuildContext context,
  required List<DriveExistingImage> images,
}) {
  final height = MediaQuery.sizeOf(context).height * 0.75;
  return showModalBottomSheet<String>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    backgroundColor: Theme.of(context).colorScheme.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (sheetContext) {
      return SizedBox(
        height: height,
        child: ActionSheetShell(
          icon: Icons.photo_library_outlined,
          title: 'Choose existing',
          subtitle: 'Photos already in the shared folder',
          children: [
            for (final image in images)
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                child: ListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  leading: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.network(
                      image.url,
                      width: 48,
                      height: 48,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => const SizedBox(
                        width: 48,
                        height: 48,
                        child: Icon(Icons.image_outlined),
                      ),
                    ),
                  ),
                  title: Text(
                    image.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: Text(_createdCaption(image.createdTime)),
                  onTap: () => Navigator.of(sheetContext).pop(image.url),
                ),
              ),
          ],
        ),
      );
    },
  );
}

String _createdCaption(DateTime? time) {
  if (time == null) return 'Shared photo';
  final local = time.toLocal();
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sept',
    'Oct',
    'Nov',
    'Dec',
  ];
  return '${local.day} ${months[local.month - 1]} ${local.year}';
}
