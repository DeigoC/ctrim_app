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
import '../../widgets/media/cached_image_widget.dart';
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
    final gallery = widget.eventContext.media.allMedia;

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
                _buildCoverStrip(theme, colorScheme, l10n),
                const SizedBox(height: 8),
                _buildPhotosHeader(theme, colorScheme, l10n, gallery.length),
              ]),
            ),
          ),
          if (gallery.isEmpty)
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
                        _usesPersonalPhotos
                            ? l10n.editGalleryEmptyBodyPersonal
                            : l10n.editGalleryEmptyBody,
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
                child: _buildGalleryList(gallery),
              ),
            ),
          const SliverToBoxAdapter(
            child: SizedBox(height: 32),
          ),
        ],
      ),
    );
  }

  Widget _buildCoverStrip(
    ThemeData theme,
    ColorScheme colorScheme,
    AppLocalizations l10n,
  ) {
    final headMedia = widget.eventContext.head.media;
    final coverSrc = widget.eventContext.head.getKeyGraphic();

    return Card(
      elevation: 0,
      margin: const EdgeInsets.symmetric(vertical: 8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colorScheme.outline.withValues(alpha: 0.12)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.photo_outlined,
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
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        l10n.editGalleryShownOnBulletinCard,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: _onKeyMediaHelpClick,
                  icon: Icon(Icons.help_outline, color: colorScheme.primary),
                  tooltip: l10n.editGalleryKeyMediaTitle,
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (headMedia.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  border: Border.all(
                    color: colorScheme.outline.withValues(alpha: 0.3),
                  ),
                  borderRadius: BorderRadius.circular(12),
                  color: colorScheme.surfaceContainerLow,
                ),
                child: Column(
                  children: [
                    Icon(
                      Icons.photo_outlined,
                      size: 40,
                      color: colorScheme.onSurface.withValues(alpha: 0.4),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      l10n.editGalleryNothingOnCard,
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: colorScheme.onSurface.withValues(alpha: 0.7),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      l10n.editGalleryNothingOnCardHint,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              )
            else
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildCoverThumb(
                    coverSrc: coverSrc,
                    colorScheme: colorScheme,
                    l10n: l10n,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (headMedia.length > 1) ...[
                          Text(
                            '${headMedia.length}/${EventHead.maxKeyMediaItems}',
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              for (var i = 0; i < headMedia.length; i++)
                                _buildOnCardThumb(
                                  headMedia[i],
                                  index: i,
                                  isCover: headMedia[i]['type'] == 'img' &&
                                      headMedia[i]['src'] == coverSrc,
                                  l10n: l10n,
                                  colorScheme: colorScheme,
                                ),
                            ],
                          ),
                        ] else
                          Text(
                            l10n.editGalleryShownOnBulletinCard,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _onChooseTemplateCover,
              icon: const Icon(Icons.image_outlined, size: 18),
              label: Text(l10n.editGalleryChangeCover),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCoverThumb({
    required String? coverSrc,
    required ColorScheme colorScheme,
    required AppLocalizations l10n,
  }) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(
        width: 96,
        height: 96,
        child: Stack(
          fit: StackFit.expand,
          children: [
            ColoredBox(color: colorScheme.surfaceContainerHighest),
            if (coverSrc != null && coverSrc.isNotEmpty)
              CachedImageWidget(
                imageUrl: coverSrc,
                fit: BoxFit.cover,
                width: 96,
                height: 96,
              )
            else
              Icon(
                Icons.photo_outlined,
                color: colorScheme.onSurface.withValues(alpha: 0.4),
              ),
            Positioned(
              left: 6,
              bottom: 6,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  l10n.editGalleryCoverBadge,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: colorScheme.onPrimaryContainer,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOnCardThumb(
    Map<String, dynamic> entry, {
    required int index,
    required bool isCover,
    required AppLocalizations l10n,
    required ColorScheme colorScheme,
  }) {
    final bool isVideo = entry['type'] == 'vid';
    final String src = entry['src'] as String? ?? '';
    return InkWell(
      onTap: () => _showOnCardItemActions(entry, index: index),
      borderRadius: BorderRadius.circular(10),
      child: Ink(
        width: 56,
        height: 56,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isCover
                ? colorScheme.primary
                : colorScheme.outline.withValues(alpha: 0.3),
            width: isCover ? 2 : 1,
          ),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (!isVideo && src.isNotEmpty)
                CachedImageWidget(
                  imageUrl: src,
                  fit: BoxFit.cover,
                  width: 56,
                  height: 56,
                )
              else
                ColoredBox(
                  color: colorScheme.surfaceContainerHighest,
                  child: Icon(
                    Icons.videocam,
                    size: 20,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              if (isCover)
                Align(
                  alignment: Alignment.bottomCenter,
                  child: Container(
                    width: double.infinity,
                    color: colorScheme.primary.withValues(alpha: 0.85),
                    padding: const EdgeInsets.symmetric(vertical: 1),
                    child: Text(
                      l10n.editGalleryCoverBadge,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.w600,
                        color: colorScheme.onPrimary,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPhotosHeader(
    ThemeData theme,
    ColorScheme colorScheme,
    AppLocalizations l10n,
    int count,
  ) {
    return Card(
      elevation: 0,
      margin: const EdgeInsets.symmetric(vertical: 8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colorScheme.outline.withValues(alpha: 0.12)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: colorScheme.secondaryContainer,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.photo_library_outlined,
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
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        l10n.editGalleryPostMediaSubtitle(count),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: _onPostMediaHelpClick,
                  icon: Icon(Icons.help_outline, color: colorScheme.primary),
                  tooltip: l10n.editGalleryPostMediaTitle,
                ),
              ],
            ),
            const SizedBox(height: 12),
            // Personal folder is the filled primary. Shared folder and URLs
            // stay under More ways to add.
            FilledButton.icon(
              onPressed: _onChooseFromThisMonth,
              icon: const Icon(Icons.photo_library_outlined, size: 18),
              label: Text(
                _usesPersonalPhotos
                    ? l10n.editGalleryYourPhotos
                    : l10n.editGalleryChooseFromThisMonth,
              ),
            ),
            if (_usesPersonalPhotos) ...[
              const SizedBox(height: 8),
              FilledButton.tonalIcon(
                onPressed: _onUploadLeaderPhotos,
                icon: const Icon(Icons.upload_outlined, size: 18),
                label: Text(l10n.editGalleryUploadPhotos),
              ),
            ],
            const SizedBox(height: 4),
            Align(
              alignment: Alignment.center,
              child: TextButton(
                onPressed: _showMoreWaysToAdd,
                child: Text(l10n.editGalleryMoreWaysToAddButton),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGalleryList(List<Map<String, dynamic>> items) {
    final bool wide = ResponsiveLayout.isWideScreenOf(context);
    if (items.length >= 2 && !wide) {
      return ReorderableListView.builder(
        shrinkWrap: true,
        primary: false,
        physics: const NeverScrollableScrollPhysics(),
        buildDefaultDragHandles: false,
        padding: EdgeInsets.zero,
        itemCount: items.length,
        onReorder: _onReorderGalleryList,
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
            child: _buildQuietMediaTile(
              items[index],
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
        itemBuilder: (_, index) => _buildQuietMediaTile(
          items[index],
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
            child: _buildQuietMediaTile(
              items[index],
              index: index,
              enableDrag: false,
            ),
          ),
      ],
    );
  }

  void _reorderGallery({required int from, required int to}) {
    setState(() {
      widget.eventContext.media.moveMediaFile(from, to);
    });
    widget.eventContext.allowSavingOfTheEdit();
  }

  void _onReorderGalleryList(int oldIndex, int newIndex) {
    if (newIndex > oldIndex) newIndex -= 1;
    if (oldIndex == newIndex) return;
    _reorderGallery(from: oldIndex, to: newIndex);
  }

  Widget _buildQuietMediaTile(
    Map<String, dynamic> thisEntry, {
    required int index,
    required bool enableDrag,
  }) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final l10n = AppLocalizations.of(context)!;
    final String src = thisEntry['src'] as String? ?? '';
    final bool isVideo = thisEntry['type'] == 'vid';
    final bool onCard = widget.eventContext.head.containsMediaItem(src);
    final bool isCover =
        thisEntry['type'] == 'img' && src == widget.eventContext.head.getKeyGraphic();
    final String caption = (thisEntry['title'] as String?) ?? '';

    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colorScheme.outline.withValues(alpha: 0.12)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AspectRatio(
            aspectRatio: 16 / 9,
            child: Stack(
              fit: StackFit.expand,
              children: [
                ColoredBox(
                  color: colorScheme.surfaceContainerHighest.withValues(
                    alpha: 0.3,
                  ),
                  child: _buildMediaViewer(thisEntry),
                ),
                if (onCard || isCover)
                  Positioned(
                    top: 10,
                    left: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: colorScheme.primaryContainer,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        isCover
                            ? l10n.editGalleryCoverBadge
                            : l10n.editGalleryOnTheCardBadge,
                        style: theme.textTheme.labelSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: colorScheme.onPrimaryContainer,
                        ),
                      ),
                    ),
                  ),
                if (isVideo)
                  Positioned(
                    top: 10,
                    right: 48,
                    child: Icon(
                      Icons.videocam,
                      size: 18,
                      color: colorScheme.onSurface.withValues(alpha: 0.85),
                      shadows: const [
                        Shadow(blurRadius: 4, color: Colors.black54),
                      ],
                    ),
                  ),
                Positioned(
                  top: 4,
                  right: 4,
                  child: IconButton(
                    icon: const Icon(Icons.more_vert),
                    tooltip: l10n.editGalleryItemActionsTitle,
                    style: IconButton.styleFrom(
                      backgroundColor: colorScheme.surface.withValues(
                        alpha: 0.85,
                      ),
                    ),
                    onPressed: () => _showGalleryItemActions(
                      thisEntry,
                      index: index,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
            child: Row(
              children: [
                if (enableDrag)
                  ReorderableDragStartListener(
                    index: index,
                    child: Tooltip(
                      message: l10n.editGalleryMoveEarlier,
                      child: SizedBox(
                        width: 32,
                        height: 32,
                        child: Icon(
                          Icons.drag_handle,
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
                Expanded(
                  child: Text(
                    caption.isEmpty ? '—' : caption,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontStyle:
                          caption.isEmpty ? FontStyle.italic : FontStyle.normal,
                      color: caption.isEmpty
                          ? colorScheme.onSurfaceVariant
                          : colorScheme.onSurface,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMediaViewer(Map<String, dynamic> thisEntry) {
    if (thisEntry['type']!.compareTo('img') == 0) {
      return ImageMediaSlot(
        key: ValueKey('media-${thisEntry['src']}'),
        mediaEntry: thisEntry,
        onTap: null,
        postID: 'media',
      );
    }
    return VideoMediaSlot(
      postId: widget.eventContext.id,
      mediaEntry: thisEntry,
      onTap: null,
    );
  }

  void _showOnCardItemActions(
    Map<String, dynamic> entry, {
    required int index,
  }) {
    final l10n = AppLocalizations.of(context)!;
    final bool isImage = entry['type'] == 'img';
    final bool isCover = isImage &&
        entry['src'] == widget.eventContext.head.getKeyGraphic();
    final int count = widget.eventContext.head.media.length;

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
          icon: Icons.photo_outlined,
          title: l10n.editGalleryKeyMediaTitle,
          subtitle: l10n.editGalleryShownOnBulletinCard,
          children: [
            ActionSheetOptionGrid(
              children: [
                if (isImage && !isCover)
                  ActionSheetOption(
                    icon: Icons.photo_outlined,
                    color: Colors.indigo,
                    title: l10n.editGalleryMakeCover,
                    subtitle: l10n.editGalleryShownOnBulletinCard,
                    onTap: () {
                      Navigator.of(sheetContext).pop();
                      _makeCover(entry);
                    },
                  ),
                if (index > 0)
                  ActionSheetOption(
                    icon: Icons.arrow_upward,
                    color: Colors.blueGrey,
                    title: l10n.editGalleryMoveEarlier,
                    subtitle: l10n.editGalleryKeyMediaTitle,
                    onTap: () {
                      Navigator.of(sheetContext).pop();
                      _reorderOnCard(from: index, to: index - 1);
                    },
                  ),
                if (index < count - 1)
                  ActionSheetOption(
                    icon: Icons.arrow_downward,
                    color: Colors.blueGrey,
                    title: l10n.editGalleryMoveLater,
                    subtitle: l10n.editGalleryKeyMediaTitle,
                    onTap: () {
                      Navigator.of(sheetContext).pop();
                      _reorderOnCard(from: index, to: index + 1);
                    },
                  ),
                ActionSheetOption(
                  icon: Icons.remove_circle_outline,
                  color: Colors.orange,
                  title: l10n.editGalleryRemoveFromCard,
                  subtitle: l10n.editGalleryKeyMediaTitle,
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    _removeFromCard(entry['src'] as String);
                  },
                ),
              ],
            ),
          ],
        );
      },
    );
  }

  void _showGalleryItemActions(
    Map<String, dynamic> thisEntry, {
    required int index,
  }) {
    final l10n = AppLocalizations.of(context)!;
    final String src = thisEntry['src'] as String? ?? '';
    final bool isImage = thisEntry['type'] == 'img';
    final bool onCard = widget.eventContext.head.containsMediaItem(src);
    final bool isCover =
        isImage && src == widget.eventContext.head.getKeyGraphic();
    final int count = widget.eventContext.media.allMedia.length;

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
          icon: Icons.tune,
          title: l10n.editGalleryItemActionsTitle,
          subtitle: l10n.editGalleryItemActionsSubtitle,
          children: [
            ActionSheetOptionGrid(
              children: [
                if (isImage && !isCover)
                  ActionSheetOption(
                    icon: Icons.photo_outlined,
                    color: Colors.indigo,
                    title: l10n.editGalleryMakeCover,
                    subtitle: l10n.editGalleryShownOnBulletinCard,
                    onTap: () {
                      Navigator.of(sheetContext).pop();
                      _makeCover(thisEntry);
                    },
                  ),
                if (!onCard)
                  ActionSheetOption(
                    icon: Icons.add_to_photos_outlined,
                    color: Colors.teal,
                    title: l10n.editGalleryAddToCard,
                    subtitle: l10n.editGalleryKeyMediaTitle,
                    onTap: () {
                      Navigator.of(sheetContext).pop();
                      _addToCard(thisEntry);
                    },
                  ),
                if (onCard)
                  ActionSheetOption(
                    icon: Icons.remove_circle_outline,
                    color: Colors.orange,
                    title: l10n.editGalleryRemoveFromCard,
                    subtitle: l10n.editGalleryKeyMediaTitle,
                    onTap: () {
                      Navigator.of(sheetContext).pop();
                      _removeFromCard(src);
                    },
                  ),
                if (index > 0)
                  ActionSheetOption(
                    icon: Icons.arrow_upward,
                    color: Colors.blueGrey,
                    title: l10n.editGalleryMoveEarlier,
                    subtitle: l10n.editGalleryPostMediaTitle,
                    onTap: () {
                      Navigator.of(sheetContext).pop();
                      _reorderGallery(from: index, to: index - 1);
                    },
                  ),
                if (index < count - 1)
                  ActionSheetOption(
                    icon: Icons.arrow_downward,
                    color: Colors.blueGrey,
                    title: l10n.editGalleryMoveLater,
                    subtitle: l10n.editGalleryPostMediaTitle,
                    onTap: () {
                      Navigator.of(sheetContext).pop();
                      _reorderGallery(from: index, to: index + 1);
                    },
                  ),
                ActionSheetOption(
                  icon: Icons.edit_outlined,
                  color: Colors.blue,
                  title: l10n.editGalleryEditCaption,
                  subtitle: l10n.editGalleryPostMediaTitle,
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    _onEditMediaEntry(thisEntry);
                  },
                ),
                if (thisEntry['type'] == 'vid')
                  ActionSheetOption(
                    icon: Icons.video_settings,
                    color: Colors.deepPurple,
                    title: l10n.editGalleryEditVideoThumbnail,
                    subtitle: l10n.editGalleryPostMediaTitle,
                    onTap: () {
                      Navigator.of(sheetContext).pop();
                      _onEditVideoThumbnailClick(thisEntry);
                    },
                  ),
                ActionSheetOption(
                  icon: Icons.delete_outline,
                  color: Colors.red,
                  title: l10n.editGalleryDeleteMedia,
                  subtitle: l10n.editGalleryPostMediaTitle,
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    _deleteMediaClick(thisEntry);
                  },
                ),
              ],
            ),
          ],
        );
      },
    );
  }

  void _reorderOnCard({required int from, required int to}) {
    setState(() {
      widget.eventContext.head.moveMediaItem(from, to);
    });
    widget.eventContext.allowSavingOfTheEdit();
  }

  void _makeCover(Map<String, dynamic> entry) {
    if (entry['type'] != 'img') return;
    final head = widget.eventContext.head;
    final src = entry['src'] as String? ?? '';
    if (src.isEmpty) return;

    if (head.containsMediaItem(src)) {
      final index =
          head.media.indexWhere((item) => item['src'] == src);
      if (index > 0) {
        _reorderOnCard(from: index, to: 0);
      }
      return;
    }

    if (!head.hasRoomForKeyMedia) {
      final l10n = AppLocalizations.of(context)!;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            l10n.editGalleryCardFullSnack(EventHead.maxKeyMediaItems),
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setState(() {
      head.prependMediaItem(
        type: entry['type']!,
        src: src,
        title: entry['title'] ?? '',
        thumbnail: entry['thumbnailSrc'] ?? '',
      );
    });
    widget.eventContext.allowSavingOfTheEdit();
  }

  void _addToCard(Map<String, dynamic> entry) {
    final head = widget.eventContext.head;
    final src = entry['src'] as String? ?? '';
    if (src.isEmpty || head.containsMediaItem(src)) return;

    if (!head.hasRoomForKeyMedia) {
      final l10n = AppLocalizations.of(context)!;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            l10n.editGalleryCardFullSnack(EventHead.maxKeyMediaItems),
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setState(() {
      head.addKeyMediaIfRoom(
        type: entry['type']!,
        src: src,
        title: entry['title'] ?? '',
        thumbnail: entry['thumbnailSrc'] ?? '',
      );
    });
    widget.eventContext.allowSavingOfTheEdit();
  }

  void _removeFromCard(String src) {
    final match = widget.eventContext.head.media.where((e) => e['src'] == src);
    if (match.isEmpty) return;
    setState(() {
      widget.eventContext.head.removeMediaItem(match.first);
    });
    widget.eventContext.allowSavingOfTheEdit();
  }

  // * Logic

  void _showMoreWaysToAdd() {
    final l10n = AppLocalizations.of(context)!;
    final personalPhotos = _usesPersonalPhotos;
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
          subtitle: personalPhotos
              ? l10n.editGalleryMoreWaysToAddSubtitlePersonal
              : l10n.editGalleryMoreWaysToAddSubtitle,
          children: [
            ActionSheetOptionGrid(
              children: [
                if (personalPhotos)
                  ActionSheetOption(
                    icon: Icons.folder_shared_outlined,
                    color: Colors.blueGrey,
                    title: l10n.editGallerySharedMonthFolder,
                    subtitle: l10n.editGallerySharedMonthFolderSubtitle,
                    onTap: () {
                      Navigator.of(sheetContext).pop();
                      _onBulkAddMediaTap(
                        initialTab: BulkAddMediaTab.thisMonth,
                      );
                    },
                  ),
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

  bool get _usesPersonalPhotos {
    return LeaderDriveMediaAccess.canUseLeaderMonthPicker(
      Provider.of<AppContext>(context, listen: false),
    );
  }

  void _onChooseFromThisMonth() {
    final appContext = Provider.of<AppContext>(context, listen: false);
    if (LeaderDriveMediaAccess.canUseLeaderMonthPicker(appContext)) {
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
      title: 'Your photos',
      subtitle: 'Loading your photos…',
      errorTitle: 'Could not load photos',
      action: () async {
        images = await listPersonalDrivePhotos(
          currentMonthFolderId: folderId,
          user: appContext.currentUser,
        );
      },
    );
    if (!ok || !mounted) return;
    final list = images ?? const <DriveExistingImage>[];
    if (list.isEmpty) {
      await DialogManager.showAlertDialog(
        context: context,
        title: 'No photos yet',
        content:
            'Use Upload photos first, or add one with More ways to add.',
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

  void _deleteMediaClick(final Map<String, dynamic> thisEntry) {
    DialogManager.showConfirmationDialog(
            context: context,
            title: 'Delete Media Item',
            content: 'Are you sure you want to continue?')
        .then((confirmation) {
      if (confirmation) {
        final src = thisEntry['src'] as String? ?? '';
        setState(() {
          widget.eventContext.media.removeMediaFile(thisEntry);
          if (src.isNotEmpty) {
            final onCard = widget.eventContext.head.media
                .where((e) => e['src'] == src);
            if (onCard.isNotEmpty) {
              widget.eventContext.head.removeMediaItem(onCard.first);
            }
          }
        });
        widget.eventContext.allowSavingOfTheEdit();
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
      icon: Icons.photo_outlined,
      title: 'On the post card',
      content:
          'These photos appear on the bulletin card.\n\n'
          '• The first image is the cover\n'
          '• Tap a small thumb to make cover, reorder, or remove from the card\n'
          '• Up to ${EventHead.maxKeyMediaItems} items\n'
          '• Change cover picks a template image',
    );
  }

  void _onPostMediaHelpClick() {
    DialogManager.showAlertDialog(
      context: context,
      icon: Icons.photo_library_outlined,
      title: 'Photos',
      content: _usesPersonalPhotos
          ? 'Photos and videos on the Media tab.\n\n'
              '• Your photos lists everything in your folder, including other posts\n'
              '• Upload photos adds new ones from your device into that folder\n'
              '• More ways to add covers a shared folder, a folder link, or a single image/video URL\n'
              '• Use ⋯ on a photo for cover, card, order, caption, or delete\n'
              '• New items appear on the post card while there is room'
          : 'Photos and videos on the Media tab.\n\n'
              '• Choose from this month to add several at once\n'
              '• More ways to add covers a folder link or a single image/video URL\n'
              '• Use ⋯ on a photo for cover, card, order, caption, or delete\n'
              '• New items appear on the post card while there is room',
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
