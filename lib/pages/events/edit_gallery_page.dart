import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/event/event_head.dart';
import '../../src/localization/app_localizations.dart';
import '../../utility/app_context.dart';
import '../../utility/dialog_manager.dart';
import '../../utility/drive_upload_policy.dart';
import '../../utility/drive_upload_service.dart';
import '../../utility/event_context.dart';
import '../../utility/cache/local_data_manager.dart';
import '../../utility/leader_drive_media_access.dart';
import '../../widgets/media/image_media_slot.dart';
import '../../widgets/media/video_media_slot.dart';
import '../../widgets/common/action_sheet.dart';
import '../../widgets/common/app_dialog.dart';
import '../../widgets/paired_row_list.dart';
import 'add_media_file_page.dart';
import 'bulk_add_media_page.dart';
import 'drive_existing_photo_sheet.dart';
import 'select_template_cover_page.dart';
import '../../utility/responsive_layout.dart';

class EditGalleryPage extends StatefulWidget {
  const EditGalleryPage({super.key, required this.eventContext});
  final EventContext eventContext;

  @override
  State<EditGalleryPage> createState() => _EditGalleryPageState();
}

class _EditGalleryPageState extends State<EditGalleryPage> {
  late final List<String> _originalGallerySrcs;
  late final List<String> _originalHeadSrcs;
  final Map<String, String> _originalGalleryCaptions = {};
  final Map<String, String> _originalHeadCaptions = {};

  @override
  void initState() {
    _originalGallerySrcs = List<String>.from(widget.eventContext.media.allMedia
        .map<String>((e) => e['src']!)
        .toList());
    _originalHeadSrcs = List<String>.from(
        widget.eventContext.head.media.map<String>((e) => e['src']!).toList());

    for (var entry in widget.eventContext.media.allMedia) {
      _originalGalleryCaptions[entry['src']!] = entry['title']!;
    }
    for (var entry in widget.eventContext.head.media) {
      _originalHeadCaptions[entry['src']!] = entry['title']!;
    }
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return PopScope(
        onPopInvokedWithResult: (didPop, result) {
          if (!widget.eventContext.canSaveTheEditing) {
            _shouldBeAbleToSave();
          }
        },
        child: Scaffold(
          backgroundColor: colorScheme.surface,
          body: _buildBody(),
        ));
  }

  Widget _buildBody() {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final l10n = AppLocalizations.of(context)!;
    final double webHorizontalPadding = ResponsiveLayout.horizontalGutter(
        MediaQuery.sizeOf(context).width,
        narrowPadding: 16);

    return SafeArea(
      top: false,
      child: CustomScrollView(
        slivers: [
          SliverAppBar(
            snap: true,
            floating: true,
            title: const Text('Edit Gallery'),
            backgroundColor: colorScheme.surface,
            foregroundColor: colorScheme.onSurface,
          ),
          SliverPadding(
            padding: EdgeInsets.symmetric(
                horizontal: webHorizontalPadding, vertical: 8),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                // Key Media Section
                Card(
                  elevation: 0,
                  margin: const EdgeInsets.symmetric(vertical: 8),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(
                        color: colorScheme.outline.withValues(alpha: 0.12)),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: colorScheme.primaryContainer,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Icon(
                                Icons.star,
                                color: colorScheme.onPrimaryContainer,
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    l10n.editGalleryKeyMediaTitle,
                                    style:
                                        theme.textTheme.titleMedium?.copyWith(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  Text(
                                    l10n.editGalleryKeyMediaSubtitle(
                                      widget.eventContext.head.media.length,
                                      EventHead.maxKeyMediaItems,
                                    ),
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: colorScheme.onSurface
                                          .withValues(alpha: 0.6),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              onPressed: _onKeyMediaHelpClick,
                              icon: Icon(
                                Icons.help_outline,
                                color: colorScheme.primary,
                              ),
                              tooltip: 'Learn about cover photos',
                            ),
                          ],
                        ),
                        if (widget.eventContext.head.media.isNotEmpty) ...[
                          const SizedBox(height: 16),
                          if (widget.eventContext.head.media.length >= 2) ...[
                            Text(
                              _reorderHint(
                                canDrag:
                                    !ResponsiveLayout.isWideScreenOf(context),
                                detail:
                                    'The first image is the cover on the post card.',
                              ),
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colorScheme.onSurface
                                    .withValues(alpha: 0.6),
                              ),
                            ),
                            const SizedBox(height: 12),
                          ],
                          _buildMediaCollection(
                            items: widget.eventContext.head.media,
                            isKey: true,
                          ),
                        ] else ...[
                          const SizedBox(height: 16),
                          Container(
                            padding: const EdgeInsets.all(24),
                            decoration: BoxDecoration(
                              border: Border.all(
                                color:
                                    colorScheme.outline.withValues(alpha: 0.3),
                              ),
                              borderRadius: BorderRadius.circular(12),
                              color: colorScheme.surface,
                            ),
                            child: Column(
                              children: [
                                Icon(
                                  Icons.star_border,
                                  size: 48,
                                  color: colorScheme.onSurface
                                      .withValues(alpha: 0.4),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'Nothing on the post card yet',
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    color: colorScheme.onSurface
                                        .withValues(alpha: 0.6),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Add photos below, then mark one for the card',
                                  textAlign: TextAlign.center,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: colorScheme.onSurface
                                        .withValues(alpha: 0.5),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                        const SizedBox(height: 12),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: OutlinedButton.icon(
                            onPressed: _onChooseTemplateCover,
                            icon: const Icon(Icons.image_outlined, size: 18),
                            label: const Text('Change cover'),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Pick a template cover, or add your own photo below and mark it for the card.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurface.withValues(alpha: 0.6),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 8),

                // Gallery section header + happy-path add
                Card(
                  elevation: 0,
                  margin: const EdgeInsets.symmetric(vertical: 8),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(
                        color: colorScheme.outline.withValues(alpha: 0.12)),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: colorScheme.secondaryContainer,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Icon(
                                Icons.photo_library,
                                color: colorScheme.onSecondaryContainer,
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    l10n.editGalleryPostMediaTitle,
                                    style:
                                        theme.textTheme.titleMedium?.copyWith(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  Text(
                                    l10n.editGalleryPostMediaSubtitle(
                                      widget.eventContext.media.allMedia.length,
                                    ),
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: colorScheme.onSurface
                                          .withValues(alpha: 0.6),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              onPressed: _onPostMediaHelpClick,
                              icon: Icon(
                                Icons.help_outline,
                                color: colorScheme.primary,
                              ),
                              tooltip: 'Learn about the gallery',
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        if (_showLeaderPhotoUpload) ...[
                          SizedBox(
                            width: double.infinity,
                            child: FilledButton.icon(
                              onPressed: _onUploadLeaderPhotos,
                              icon: const Icon(Icons.upload_outlined, size: 18),
                              label: Text(l10n.editGalleryUploadPhotos),
                            ),
                          ),
                          const SizedBox(height: 8),
                          SizedBox(
                            width: double.infinity,
                            child: FilledButton.tonalIcon(
                              onPressed: _onChooseFromThisMonth,
                              icon: const Icon(Icons.photo_library_outlined,
                                  size: 18),
                              label: Text(l10n.editGalleryChooseFromThisMonth),
                            ),
                          ),
                        ] else
                          SizedBox(
                            width: double.infinity,
                            child: FilledButton.icon(
                              onPressed: _onChooseFromThisMonth,
                              icon: const Icon(Icons.photo_library_outlined,
                                  size: 18),
                              label: Text(l10n.editGalleryChooseFromThisMonth),
                            ),
                          ),
                        const SizedBox(height: 8),
                        Align(
                          alignment: Alignment.center,
                          child: TextButton(
                            onPressed: _showMoreWaysToAdd,
                            child: Text(l10n.editGalleryMoreWaysToAddButton),
                          ),
                        ),
                        if (widget.eventContext.media.allMedia.length >= 2) ...[
                          const SizedBox(height: 4),
                          Text(
                            _reorderHint(
                              canDrag:
                                  !ResponsiveLayout.isWideScreenOf(context),
                              detail:
                                  'This is the order people see in the gallery.',
                            ),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color:
                                  colorScheme.onSurface.withValues(alpha: 0.6),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ]),
            ),
          ),
          // Gallery list
          if (widget.eventContext.media.allMedia.isEmpty)
            SliverPadding(
              padding: EdgeInsets.symmetric(horizontal: webHorizontalPadding),
              sliver: SliverToBoxAdapter(
                child: Container(
                  margin: const EdgeInsets.symmetric(vertical: 8),
                  padding: const EdgeInsets.all(32),
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: colorScheme.outline.withValues(alpha: 0.3),
                    ),
                    borderRadius: BorderRadius.circular(16),
                    color: colorScheme.surfaceContainerLow,
                  ),
                  child: Column(
                    children: [
                      Icon(
                        Icons.add_photo_alternate_outlined,
                        size: 64,
                        color: colorScheme.onSurface.withValues(alpha: 0.4),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        l10n.editGalleryEmptyTitle,
                        style: theme.textTheme.titleLarge?.copyWith(
                          color: colorScheme.onSurface.withValues(alpha: 0.6),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        l10n.editGalleryEmptyBody,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colorScheme.onSurface.withValues(alpha: 0.5),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            )
          else
            SliverPadding(
              padding: EdgeInsets.symmetric(horizontal: webHorizontalPadding),
              sliver: SliverToBoxAdapter(
                child: _buildMediaCollection(
                  items: widget.eventContext.media.allMedia,
                  isKey: false,
                ),
              ),
            ),
          const SliverToBoxAdapter(
            child: SizedBox(height: 32),
          ),
        ],
      ),
    );
  }

  String _reorderHint({required bool canDrag, required String detail}) {
    final String gesture = canDrag
        ? 'Drag the handle or use the arrows to change the order.'
        : 'Use the arrows to change the order.';
    return '$gesture $detail';
  }

  Widget _buildMediaCollection({
    required List<Map<String, dynamic>> items,
    required bool isKey,
  }) {
    final bool wide = ResponsiveLayout.isWideScreenOf(context);
    if (items.length >= 2 && !wide) {
      return ReorderableListView.builder(
        shrinkWrap: true,
        primary: false,
        physics: const NeverScrollableScrollPhysics(),
        buildDefaultDragHandles: false,
        padding: EdgeInsets.zero,
        itemCount: items.length,
        onReorder: (oldIndex, newIndex) =>
            _onReorderList(isKey, oldIndex, newIndex),
        proxyDecorator: (child, index, animation) {
          return Material(
            elevation: 6,
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(16),
            child: child,
          );
        },
        itemBuilder: (context, index) {
          return Padding(
            key: ObjectKey(items[index]),
            padding: EdgeInsets.only(bottom: index < items.length - 1 ? 12 : 0),
            child: _buildMediaBox(
              items[index],
              isKey,
              index: index,
              enableDrag: true,
            ),
          );
        },
      );
    }

    if (wide) {
      return PairedRowList(
        itemCount: items.length,
        runSpacing: 12,
        itemBuilder: (_, index) => _buildMediaBox(
          items[index],
          isKey,
          index: index,
          enableDrag: false,
        ),
      );
    }

    return Column(
      children: [
        for (var index = 0; index < items.length; index++)
          Padding(
            padding: EdgeInsets.only(bottom: index < items.length - 1 ? 12 : 0),
            child: _buildMediaBox(
              items[index],
              isKey,
              index: index,
              enableDrag: false,
            ),
          ),
      ],
    );
  }

  String _mediaKindLabel(
    Map<String, dynamic> entry, {
    required int index,
    required int count,
    required bool isCover,
  }) {
    if (isCover) return 'Cover';
    final String kind = entry['type'] == 'vid' ? 'Video' : 'Image';
    if (count < 2) return kind;
    return '${index + 1} · $kind';
  }

  Widget _buildOrderIconButton({
    required IconData icon,
    required String tooltip,
    required VoidCallback? onPressed,
  }) {
    return IconButton(
      icon: Icon(icon, size: 20),
      tooltip: tooltip,
      onPressed: onPressed,
      style: IconButton.styleFrom(
        minimumSize: const Size(32, 32),
        padding: const EdgeInsets.all(4),
      ),
    );
  }

  Widget _buildKeyReorderActions(
    Map<String, dynamic> entry,
    int index,
    int count,
  ) {
    final bool isImage = entry['type'] == 'img';
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        if (index > 0)
          OutlinedButton.icon(
            onPressed: () =>
                _reorderMedia(isKey: true, from: index, to: index - 1),
            icon: const Icon(Icons.arrow_upward, size: 18),
            label: const Text('Earlier'),
          ),
        if (index < count - 1)
          OutlinedButton.icon(
            onPressed: () =>
                _reorderMedia(isKey: true, from: index, to: index + 1),
            icon: const Icon(Icons.arrow_downward, size: 18),
            label: const Text('Later'),
          ),
        if (isImage && index != 0)
          FilledButton.tonalIcon(
            onPressed: () => _reorderMedia(isKey: true, from: index, to: 0),
            icon: const Icon(Icons.photo_outlined, size: 18),
            label: const Text('Make cover'),
          ),
      ],
    );
  }

  void _reorderMedia({
    required bool isKey,
    required int from,
    required int to,
  }) {
    setState(() {
      if (isKey) {
        widget.eventContext.head.moveMediaItem(from, to);
      } else {
        widget.eventContext.media.moveMediaFile(from, to);
      }
    });
    widget.eventContext.allowSavingOfTheEdit();
  }

  void _onReorderList(bool isKey, int oldIndex, int newIndex) {
    if (newIndex > oldIndex) newIndex -= 1;
    if (oldIndex == newIndex) return;
    _reorderMedia(isKey: isKey, from: oldIndex, to: newIndex);
  }

  Widget _buildMediaBox(
    final Map<String, dynamic> thisEntry,
    final bool isKey, {
    required int index,
    required bool enableDrag,
  }) {
    final int count = isKey
        ? widget.eventContext.head.media.length
        : widget.eventContext.media.allMedia.length;
    final bool isCover = isKey &&
        thisEntry['type'] == 'img' &&
        thisEntry['src'] == widget.eventContext.head.getKeyGraphic();
    final bool isPartOfHead =
        !isKey && widget.eventContext.head.containsMediaItem(thisEntry['src']!);

    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
            color:
                Theme.of(context).colorScheme.outline.withValues(alpha: 0.12)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Stack(
            children: [
              AspectRatio(
                aspectRatio: 16 / 9,
                child: Container(
                  decoration: BoxDecoration(
                    color: Theme.of(context)
                        .colorScheme
                        .surfaceContainerHighest
                        .withValues(alpha: 0.3),
                  ),
                  child: _buildMediaViewer(thisEntry, isKey),
                ),
              ),
              // Gradient overlay for better button visibility
              Positioned.fill(
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topRight,
                      end: Alignment.center,
                      colors: [
                        Colors.black.withValues(alpha: 0.6),
                        Colors.transparent,
                      ],
                      stops: const [0.0, 0.7],
                    ),
                  ),
                ),
              ),
              // Quick action buttons overlay
              Positioned(
                top: 12,
                right: 12,
                child: _buildQuickActions(thisEntry, isKey),
              ),
              // Media type indicator
              Positioned(
                top: 12,
                left: 12,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.7),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        thisEntry['type'] == 'vid'
                            ? Icons.videocam
                            : Icons.image,
                        size: 14,
                        color: Colors.white,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        _mediaKindLabel(
                          thisEntry,
                          index: index,
                          count: count,
                          isCover: isCover,
                        ),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          Container(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    if (enableDrag)
                      ReorderableDragStartListener(
                        index: index,
                        child: Tooltip(
                          message: 'Drag to reorder',
                          child: SizedBox(
                            width: 36,
                            height: 36,
                            child: Icon(
                              Icons.drag_handle,
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant,
                            ),
                          ),
                        ),
                      ),
                    if (isPartOfHead || isKey)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.primaryContainer,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.star,
                              size: 14,
                              color: Theme.of(context)
                                  .colorScheme
                                  .onPrimaryContainer,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              isCover ? 'Cover' : 'Key Media',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: Theme.of(context)
                                    .colorScheme
                                    .onPrimaryContainer,
                              ),
                            ),
                          ],
                        ),
                      ),
                    const Spacer(),
                    if (!isKey && count >= 2) ...[
                      _buildOrderIconButton(
                        icon: Icons.arrow_upward,
                        tooltip: 'Move earlier',
                        onPressed: index == 0
                            ? null
                            : () => _reorderMedia(
                                  isKey: false,
                                  from: index,
                                  to: index - 1,
                                ),
                      ),
                      _buildOrderIconButton(
                        icon: Icons.arrow_downward,
                        tooltip: 'Move later',
                        onPressed: index >= count - 1
                            ? null
                            : () => _reorderMedia(
                                  isKey: false,
                                  from: index,
                                  to: index + 1,
                                ),
                      ),
                    ],
                    // Quick caption edit
                    IconButton(
                      icon: Icon(
                        Icons.edit_outlined,
                        size: 20,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                      onPressed: () => _onEditMediaEntry(thisEntry),
                      tooltip: 'Edit Caption',
                      style: IconButton.styleFrom(
                        minimumSize: const Size(32, 32),
                        padding: const EdgeInsets.all(4),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  thisEntry['title']!.isEmpty
                      ? 'No caption added'
                      : thisEntry['title']!,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontStyle: thisEntry['title']!.isEmpty
                            ? FontStyle.italic
                            : FontStyle.normal,
                        color: thisEntry['title']!.isEmpty
                            ? Theme.of(context)
                                .colorScheme
                                .onSurface
                                .withValues(alpha: 0.5)
                            : Theme.of(context).colorScheme.onSurface,
                        fontWeight: thisEntry['title']!.isEmpty
                            ? FontWeight.normal
                            : FontWeight.w500,
                      ),
                ),
                if (isKey && count >= 2) ...[
                  const SizedBox(height: 12),
                  _buildKeyReorderActions(thisEntry, index, count),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMediaViewer(
      final Map<String, dynamic> thisEntry, final bool isKey) {
    if (thisEntry['type']!.compareTo('img') == 0) {
      return ImageMediaSlot(
        key: ValueKey('${isKey ? 'key' : 'media'}-${thisEntry['src']}'),
        mediaEntry: thisEntry,
        onTap: null,
        postID: isKey ? 'key' : 'media',
      );
    }
    return VideoMediaSlot(
        postId: widget.eventContext.id, mediaEntry: thisEntry, onTap: null);
  }

  Widget _buildQuickActions(
      final Map<String, dynamic> thisEntry, final bool isKey) {
    final List<Widget> actions = [];

    // Star/Unstar action for non-key media
    if (!isKey && _canBeKeyMedia(thisEntry['src']!)) {
      actions.add(
        _buildActionButton(
          icon: Icons.star_border,
          color: Colors.amber,
          onPressed: () => _addMediaAsKeyClick(thisEntry),
          tooltip: 'Set as Key Media',
        ),
      );
    }

    // Remove from key media (for key media items)
    if (isKey) {
      actions.add(
        _buildActionButton(
          icon: Icons.star,
          color: Colors.amber,
          onPressed: () => _deleteMediaClick(thisEntry, isKey),
          tooltip: 'Remove from Key Media',
        ),
      );
    }

    // Video thumbnail edit (for videos only)
    if (thisEntry['type'] == 'vid') {
      actions.add(
        _buildActionButton(
          icon: Icons.video_settings,
          color: Colors.blue,
          onPressed: () => _onEditVideoThumbnailClick(thisEntry),
          tooltip: 'Edit Video Thumbnail',
        ),
      );
    }

    // Delete action
    if (!isKey) {
      actions.add(
        _buildActionButton(
          icon: Icons.delete_outline,
          color: Colors.red,
          onPressed: () => _deleteMediaClick(thisEntry, isKey),
          tooltip: 'Delete Media',
        ),
      );
    }

    if (actions.isEmpty) return const SizedBox.shrink();

    return Column(
      children: actions
          .map((action) => Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: action,
              ))
          .toList(),
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required Color color,
    required VoidCallback onPressed,
    required String tooltip,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: color.withValues(alpha: 0.3),
          width: 1,
        ),
      ),
      child: IconButton(
        icon: Icon(icon, color: color, size: 18),
        onPressed: onPressed,
        tooltip: tooltip,
        constraints: const BoxConstraints(
          minWidth: 36,
          minHeight: 36,
        ),
        padding: const EdgeInsets.all(6),
      ),
    );
  }

  // * Logic

  void _showMoreWaysToAdd() {
    final l10n = AppLocalizations.of(context)!;
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(28),
          topRight: Radius.circular(28),
        ),
      ),
      builder: (sheetContext) {
        return ActionSheetShell(
          icon: Icons.add_photo_alternate_outlined,
          title: l10n.editGalleryMoreWaysToAddTitle,
          subtitle: l10n.editGalleryMoreWaysToAddSubtitle,
          children: [
            ActionSheetOptionGrid(
              children: [
                ActionSheetOption(
                  icon: Icons.create_new_folder_outlined,
                  color: Colors.teal,
                  title: l10n.editGalleryBulkAddFromFolder,
                  subtitle: l10n.editGalleryBulkAddFromFolderSubtitle,
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    _onBulkAddMediaTap(
                      initialTab: BulkAddMediaTab.driveFolder,
                    );
                  },
                ),
                ActionSheetOption(
                  icon: Icons.image_outlined,
                  color: Colors.indigo,
                  title: l10n.editGalleryAddImage,
                  subtitle: l10n.editGalleryAddImageSubtitle,
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    _onAddMediaTap(initialIsVideo: false);
                  },
                ),
                ActionSheetOption(
                  icon: Icons.videocam_outlined,
                  color: Colors.deepPurple,
                  title: l10n.editGalleryAddVideo,
                  subtitle: l10n.editGalleryAddVideoSubtitle,
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    _onAddMediaTap(initialIsVideo: true);
                  },
                ),
              ],
            ),
          ],
        );
      },
    );
  }

  void _onAddMediaTap({bool initialIsVideo = false}) {
    Navigator.push(
        context,
        MaterialPageRoute(
            builder: (_) => AddMediaFilePage(
                  eventContext: widget.eventContext,
                  initialIsVideo: initialIsVideo,
                ))).then((_) {
      setState(() {});
    });
  }

  bool get _showLeaderPhotoUpload {
    final isCellGroupPost = widget.eventContext.head.cellGroupIDs.isNotEmpty;
    if (!isCellGroupPost) return false;
    return LeaderDriveMediaAccess.canUseLeaderMonthPicker(
      Provider.of<AppContext>(context, listen: false),
    );
  }

  void _onChooseFromThisMonth() {
    final appContext = Provider.of<AppContext>(context, listen: false);
    final isCellGroupPost =
        widget.eventContext.head.cellGroupIDs.isNotEmpty;
    if (isCellGroupPost &&
        LeaderDriveMediaAccess.canUseLeaderMonthPicker(appContext)) {
      _onChooseLeaderMonthPhotos(appContext);
      return;
    }
    _onBulkAddMediaTap(initialTab: BulkAddMediaTab.thisMonth);
  }

  Future<void> _onUploadLeaderPhotos() async {
    final appContext = Provider.of<AppContext>(context, listen: false);
    final upload = DriveUploadService();

    List<PickedDriveImage>? picked;
    try {
      picked = await upload.pickImages();
    } on DriveUploadException catch (error) {
      if (!mounted) return;
      await DialogManager.showAlertDialog(
        context: context,
        title: 'Could not open those photos',
        content: error.message,
        isError: true,
      );
      return;
    }
    if (picked == null || picked.isEmpty || !mounted) return;

    final monthFolderId = await ensureLeaderMonthFolderId(
      context: context,
      user: appContext.currentUser,
    );
    if (monthFolderId == null || !mounted) return;
    final folderId = monthFolderId;
    final images = List<PickedDriveImage>.from(picked);

    var added = 0;
    var skippedLarge = 0;
    var failed = 0;
    final existing = <String>{
      for (final item in widget.eventContext.media.allMedia)
        if (item['src'] is String) item['src'] as String,
      for (final item in widget.eventContext.head.media)
        if (item['src'] is String) item['src'] as String,
    };

    final ok = await DialogManager.runWithSteppedProgressDialog(
      context: context,
      title: 'Upload photos',
      initialMessage: 'Preparing…',
      errorTitle: 'Upload failed',
      action: (onProgress) async {
        final total = images.length;
        for (var i = 0; i < images.length; i++) {
          final image = images[i];
          final index = i + 1;
          final action = DriveUploadPolicy.actionForSize(image.bytes.length);
          if (action == DriveUploadAction.reject) {
            skippedLarge++;
            onProgress(
              completed: index,
              total: total,
              message: 'Skipping oversized photo ($index of $total)…',
            );
            continue;
          }
          try {
            onProgress(
              completed: i,
              total: total,
              message: action == DriveUploadAction.compress
                  ? 'Compressing $index of $total…'
                  : 'Uploading $index of $total…',
            );
            final prepared = await upload.prepareImage(image);
            onProgress(
              completed: i,
              total: total,
              message: 'Uploading $index of $total…',
            );
            final uploaded = await upload.upload(
              prepared,
              folderId: folderId,
            );
            if (existing.contains(uploaded.url)) {
              onProgress(
                completed: index,
                total: total,
                message: 'Already on this post ($index of $total)',
              );
              continue;
            }
            widget.eventContext.media.addMediaFile({
              'title': '',
              'src': uploaded.url,
              'type': 'img',
            });
            widget.eventContext.head.addKeyMediaIfRoom(
              type: 'img',
              src: uploaded.url,
              title: '',
              thumbnail: '',
            );
            existing.add(uploaded.url);
            added++;
            onProgress(
              completed: index,
              total: total,
              message: 'Uploaded $index of $total',
            );
          } on DriveUploadException {
            failed++;
            onProgress(
              completed: index,
              total: total,
              message: 'Could not upload $index of $total',
            );
          }
        }
      },
    );
    if (!mounted) return;
    if (!ok) return;

    if (added > 0) {
      widget.eventContext.allowSavingOfTheEdit();
      setState(() {});
      _shouldBeAbleToSave();
    }

    final parts = <String>[
      if (added > 0) 'Added $added',
      if (skippedLarge > 0) 'skipped $skippedLarge over 15 MB',
      if (failed > 0) 'failed $failed',
    ];
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(parts.isEmpty ? 'Nothing added.' : parts.join(' · ')),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _onChooseLeaderMonthPhotos(AppContext appContext) async {
    final String? monthFolderId;
    try {
      monthFolderId = await ensureLeaderMonthFolderId(
        context: context,
        user: appContext.currentUser,
      );
    } on DriveUploadException catch (error) {
      if (!mounted) return;
      await DialogManager.showAlertDialog(
        context: context,
        title: 'Could not open your photo folder',
        content: error.message,
        isError: true,
      );
      return;
    }
    if (monthFolderId == null || !mounted) return;
    final folderId = monthFolderId;

    List<DriveExistingImage>? images;
    final ok = await DialogManager.runWithProgressDialog(
      context: context,
      title: 'Choose from this month',
      subtitle: 'Loading your photos…',
      errorTitle: 'Could not load photos',
      action: () async {
        images = await DriveUploadService().listImages(folderId: folderId);
      },
    );
    if (!ok || !mounted) return;
    final list = images ?? const <DriveExistingImage>[];
    if (list.isEmpty) {
      await DialogManager.showAlertDialog(
        context: context,
        title: 'No photos yet',
        content:
            'Use Upload photos first, or add one with More ways to add → Add image.',
      );
      return;
    }

    final existing = <String>{
      for (final item in widget.eventContext.media.allMedia)
        if (item['src'] is String) item['src'] as String,
      for (final item in widget.eventContext.head.media)
        if (item['src'] is String) item['src'] as String,
    };
    final selected = await showDriveExistingPhotoMultiSheet(
      context: context,
      images: list,
      alreadyAddedUrls: existing,
    );
    if (selected == null || selected.isEmpty || !mounted) return;

    var added = 0;
    for (final src in selected) {
      if (existing.contains(src)) continue;
      widget.eventContext.media.addMediaFile({
        'title': '',
        'src': src,
        'type': 'img',
      });
      widget.eventContext.head.addKeyMediaIfRoom(
        type: 'img',
        src: src,
        title: '',
        thumbnail: '',
      );
      existing.add(src);
      added++;
    }
    if (added > 0) {
      widget.eventContext.allowSavingOfTheEdit();
      setState(() {});
      _shouldBeAbleToSave();
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(added > 0 ? 'Added $added' : 'Nothing added.'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _onBulkAddMediaTap({
    BulkAddMediaTab initialTab = BulkAddMediaTab.driveFolder,
  }) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => BulkAddMediaPage(
          eventContext: widget.eventContext,
          initialTab: initialTab,
        ),
      ),
    ).then((_) {
      if (!mounted) return;
      setState(() {});
      _shouldBeAbleToSave();
    });
  }

  Future<void> _onChooseTemplateCover() async {
    final selected = await Navigator.push<Map<String, dynamic>>(
      context,
      MaterialPageRoute(
        builder: (_) => SelectTemplateCoverPage(
          preferredTitle: widget.eventContext.head.title,
          preferredLocation: widget.eventContext.head.location,
        ),
      ),
    );
    if (!mounted || selected == null) return;

    setState(() {
      widget.eventContext.head.replaceKeyGraphic(
        type: selected['type'] ?? 'img',
        src: selected['src'] ?? '',
        title: selected['title'] ?? '',
        thumbnail: selected['thumbnailSrc'] ?? '',
      );
    });
    widget.eventContext.allowSavingOfTheEdit();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
          content: Text('Cover updated — save the post to keep the change')),
    );
  }

  bool _canBeKeyMedia(final String src) {
    final head = widget.eventContext.head;
    return head.hasRoomForKeyMedia && !head.containsMediaItem(src);
  }

  bool _srcOrderMatches(
    List<String> original,
    List<Map<String, dynamic>> current,
  ) {
    if (original.length != current.length) return false;
    for (var i = 0; i < original.length; i++) {
      if (original[i] != current[i]['src']) return false;
    }
    return true;
  }

  void _shouldBeAbleToSave() {
    if (!_srcOrderMatches(
            _originalGallerySrcs, widget.eventContext.media.allMedia) ||
        !_srcOrderMatches(_originalHeadSrcs, widget.eventContext.head.media)) {
      widget.eventContext.allowSavingOfTheEdit();
      return;
    }

    for (final String src in widget.eventContext.media.allMedia
        .map<String>((e) => e['src']!)
        .toList()) {
      if (!_originalGallerySrcs.contains(src)) {
        widget.eventContext.allowSavingOfTheEdit();
        return;
      } else if (_originalGalleryCaptions.containsKey(src) &&
          _originalGalleryCaptions[src] !=
              widget.eventContext.media.allMedia
                  .firstWhere((e) => e.containsValue(src))['title']) {
        widget.eventContext.allowSavingOfTheEdit();
        return;
      }
    }

    for (final String src in widget.eventContext.head.media
        .map<String>((e) => e['src']!)
        .toList()) {
      if (!_originalHeadSrcs.contains(src)) {
        widget.eventContext.allowSavingOfTheEdit();
        return;
      } else if (_originalHeadCaptions.containsKey(src) &&
          _originalHeadCaptions[src] !=
              widget.eventContext.head.media
                  .firstWhere((e) => e.containsValue(src))['title']) {
        widget.eventContext.allowSavingOfTheEdit();
        return;
      }
    }
  }

  void _addMediaAsKeyClick(final Map<String, dynamic> thisEntry) {
    setState(() {
      // Prepend so getKeyGraphic / bulletin thumbnail use this item (first image wins).
      widget.eventContext.head.prependMediaItem(
        type: thisEntry['type']!,
        src: thisEntry['src']!,
        title: thisEntry['title'] ?? '',
        thumbnail: thisEntry['thumbnailSrc'] ?? '',
      );
    });
    widget.eventContext.allowSavingOfTheEdit();
  }

  void _deleteMediaClick(
      final Map<String, dynamic> thisEntry, final bool isKey) {
    DialogManager.showConfirmationDialog(
            context: context,
            title: 'Delete Media Item',
            content: 'Are you sure you want to continue?')
        .then((confirmation) {
      if (confirmation) {
        setState(() {
          if (isKey) {
            widget.eventContext.head.removeMediaItem(thisEntry);
          } else {
            widget.eventContext.media.removeMediaFile(thisEntry);
          }
        });
      }
    });
  }

  void _onEditMediaEntry(final Map<String, dynamic> thisEntry) {
    final TextEditingController captionController =
        TextEditingController(text: thisEntry['title']);

    showDialog(
      context: context,
      builder: (context) => AppDialog(
        icon: Icons.edit_outlined,
        title: 'Edit Caption',
        message:
            'Add a caption to describe this ${thisEntry['type'] == 'vid' ? 'video' : 'image'}',
        child: TextField(
          controller: captionController,
          decoration: AppDialog.inputDecoration(
            label: 'Caption',
            hint: 'Enter a descriptive caption...',
            prefixIcon: const Icon(Icons.title),
            maxLines: 2,
          ),
          maxLength: 32,
          maxLines: 2,
          textCapitalization: TextCapitalization.sentences,
          onChanged: (newText) => thisEntry['title'] = newText,
        ),
        actions: AppDialogActions(
          onCancel: () => Navigator.of(context).pop(),
          onConfirm: () {
            thisEntry['title'] = captionController.text.trim();
            Navigator.of(context).pop();
            setState(() {});
          },
          confirmLabel: 'Save',
        ),
      ),
    ).then((_) {
      captionController.dispose();
    });
  }

  void _onKeyMediaHelpClick() {
    DialogManager.showAlertDialog(
      context: context,
      icon: Icons.star_outline,
      title: 'On the post card',
      content:
          'These photos and videos appear on the post card.\n\n'
          '• The first image is the cover\n'
          '• Drag the handle, or use Earlier and Later, to change the order\n'
          '• Use Make cover to promote an image\n'
          '• Up to ${EventHead.maxKeyMediaItems} items\n'
          '• New gallery items are added here while there is room',
    );
  }

  void _onPostMediaHelpClick() {
    DialogManager.showAlertDialog(
      context: context,
      icon: Icons.photo_library_outlined,
      title: 'Gallery',
      content: 'Photos and videos on the Media tab.\n\n'
          '• Upload photos (cell group leaders) or Choose from this month to add several at once\n'
          '• More ways to add covers a folder link or a single image/video URL\n'
          '• New items appear on the post card while there is room\n'
          '• Drag the handle, or use the arrows, to set the gallery order\n'
          '• Add captions and custom video thumbnails as needed',
    );
  }

  void _onEditVideoThumbnailClick(final Map<String, dynamic> thisEntry) {
    debugPrint("current thumbnail is ${thisEntry['thumbnailSrc']}");
    showDialog(
        context: context,
        barrierDismissible: false,
        barrierLabel: 'Edit Thumbnail Src',
        builder: (_) => VideoThumbnailEditDialog(
            thisEntry: thisEntry, postId: widget.eventContext.id)).then((_) {
      setState(() {
        debugPrint("new thumbnail src is ${thisEntry['thumbnailSrc']}");
        // ! bear in mind there's that issue where you don't actually see the new image at first
        widget.eventContext
            .allowSavingOfTheEdit(); // just blindly allow it for now
      });
    });
  }
}

class VideoThumbnailEditDialog extends StatefulWidget {
  const VideoThumbnailEditDialog(
      {super.key, required this.thisEntry, required this.postId});
  final Map<String, dynamic> thisEntry;
  final String postId;

  @override
  State<VideoThumbnailEditDialog> createState() =>
      _VideoThumbnailEditDialogState();
}

class _VideoThumbnailEditDialogState extends State<VideoThumbnailEditDialog> {
  late final TextEditingController _tecThumbnailSrc;

  @override
  void initState() {
    final String src = widget.thisEntry['thumbnailSrc'] ?? '';
    debugPrint('src at init is $src');
    _tecThumbnailSrc =
        TextEditingController(text: widget.thisEntry['thumbnailSrc']);
    super.initState();
  }

  @override
  void dispose() {
    _tecThumbnailSrc.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppDialog(
      icon: Icons.image_outlined,
      title: 'Video thumbnail',
      message: 'Paste a public image URL used as the video preview.',
      child: TextField(
        controller: _tecThumbnailSrc,
        decoration: AppDialog.inputDecoration(
          label: 'Thumbnail URL',
          hint: 'https://...',
          suffixIcon: IconButton(
            onPressed: _onClearThumbnailSrc,
            icon: const Icon(Icons.clear),
          ),
        ),
      ),
      actions: AppDialogActions(
        onConfirm: () {
          _deleteOldThumbnail().then((_) {
            if (!context.mounted) return;
            widget.thisEntry['thumbnailSrc'] = _tecThumbnailSrc.text;
            Navigator.of(context).pop();
            Navigator.of(context).pop();
          });
        },
        confirmLabel: 'Save',
      ),
    );
  }

  void _onClearThumbnailSrc() {
    setState(() {
      _tecThumbnailSrc.clear();
    });
  }

  Future<void> _deleteOldThumbnail() async {
    final localDataManager = LocalDataManager();
    final String src = widget.thisEntry['src']!;
    final String videoKey = src.replaceAll(RegExp(r'[^\w]'), '');

    debugPrint('Deleting old video thumbnail for: ${widget.postId}/$videoKey');
    await localDataManager.deleteVideoThumbnail(widget.postId, videoKey);
  }
}
