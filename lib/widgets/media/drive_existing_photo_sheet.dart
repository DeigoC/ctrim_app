import 'package:flutter/material.dart';

import '../../utility/drive_upload_service.dart';
import '../common/action_sheet.dart';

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
          subtitle: 'Photos already in your folder',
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

/// Multi-select for gallery **Choose from this month** on a leader folder.
///
/// Returns the selected public URLs, or null if the sheet is dismissed with
/// nothing chosen.
Future<List<String>?> showDriveExistingPhotoMultiSheet({
  required BuildContext context,
  required List<DriveExistingImage> images,
  Set<String> alreadyAddedUrls = const {},
}) {
  final height = MediaQuery.sizeOf(context).height * 0.8;
  return showModalBottomSheet<List<String>>(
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
        child: _DriveExistingPhotoMultiBody(
          images: images,
          alreadyAddedUrls: alreadyAddedUrls,
        ),
      );
    },
  );
}

class _DriveExistingPhotoMultiBody extends StatefulWidget {
  const _DriveExistingPhotoMultiBody({
    required this.images,
    required this.alreadyAddedUrls,
  });

  final List<DriveExistingImage> images;
  final Set<String> alreadyAddedUrls;

  @override
  State<_DriveExistingPhotoMultiBody> createState() =>
      _DriveExistingPhotoMultiBodyState();
}

class _DriveExistingPhotoMultiBodyState
    extends State<_DriveExistingPhotoMultiBody> {
  final Set<String> _selectedUrls = {};

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final selectable = widget.images
        .where((image) => !widget.alreadyAddedUrls.contains(image.url))
        .toList();

    return ActionSheetShell(
      icon: Icons.photo_library_outlined,
      title: 'Your photos',
      subtitle: _selectedUrls.isEmpty
          ? 'Photos in your folder, including other posts'
          : '${_selectedUrls.length} selected',
      children: [
        if (selectable.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
            child: Row(
              children: [
                TextButton(
                  onPressed: () {
                    setState(() {
                      _selectedUrls
                        ..clear()
                        ..addAll(selectable.map((image) => image.url));
                    });
                  },
                  child: const Text('Select all'),
                ),
                TextButton(
                  onPressed: _selectedUrls.isEmpty
                      ? null
                      : () => setState(_selectedUrls.clear),
                  child: const Text('Clear'),
                ),
                const Spacer(),
                FilledButton(
                  onPressed: _selectedUrls.isEmpty
                      ? null
                      : () => Navigator.of(context)
                          .pop(_selectedUrls.toList(growable: false)),
                  child: const Text('Add'),
                ),
              ],
            ),
          ),
        for (final image in widget.images)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: _buildTile(theme, image),
          ),
      ],
    );
  }

  Widget _buildTile(ThemeData theme, DriveExistingImage image) {
    final alreadyAdded = widget.alreadyAddedUrls.contains(image.url);
    final selected = _selectedUrls.contains(image.url);
    return ListTile(
      enabled: !alreadyAdded,
      selected: selected,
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
      subtitle: Text(
        alreadyAdded
            ? 'Already in this post'
            : _createdCaption(image.createdTime),
      ),
      trailing: alreadyAdded
          ? Icon(Icons.check, color: theme.colorScheme.primary)
          : Checkbox(
              value: selected,
              onChanged: (value) {
                setState(() {
                  if (value == true) {
                    _selectedUrls.add(image.url);
                  } else {
                    _selectedUrls.remove(image.url);
                  }
                });
              },
            ),
      onTap: alreadyAdded
          ? null
          : () {
              setState(() {
                if (selected) {
                  _selectedUrls.remove(image.url);
                } else {
                  _selectedUrls.add(image.url);
                }
              });
            },
    );
  }
}

String _createdCaption(DateTime? time) {
  if (time == null) return 'Your photo';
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
