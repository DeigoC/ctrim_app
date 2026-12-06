import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../pages/view_gallery_page.dart';
import '../../utility/gallery_viewer.dart';
import '../../utility/network_image_helper.dart';
import '../media/cached_image_widget.dart';

/// Main graphic for a team tag. Draws nothing when [imageUrl] is empty.
class UserTagGraphic extends StatefulWidget {
  const UserTagGraphic({
    super.key,
    required this.imageUrl,
    this.height = 160,
    this.borderRadius = 16,
    this.heroTag,
    this.onTap,
    this.fit = BoxFit.cover,
    this.showFullImage = false,
    this.maxHeight = 560,
    this.minHeight = 160,
  });

  /// Fallback / fixed banner height when [showFullImage] is false.
  static const double cardHeight = 220;

  /// Cover height on the ministry detail page.
  static const double detailHeight = 280;

  final String? imageUrl;

  /// Used when [showFullImage] is false, and as the loading fallback height
  /// when the decoded size is not known yet.
  final double height;
  final double borderRadius;

  /// Shared with the tag detail header so the graphic can fly on open and close.
  final String? heroTag;

  /// When set, the graphic opens like a tappable post-head photo.
  final VoidCallback? onTap;

  /// How the photo fills its box. Ignored when [showFullImage] is true
  /// (that mode always uses [BoxFit.cover] in an aspect-matched frame).
  final BoxFit fit;

  /// Size the frame from the photo's aspect ratio (clamped) and fill the
  /// card edge-to-edge ([BoxFit.cover]). When the natural height fits under
  /// [maxHeight], the whole photo shows with no letterbox bars.
  final bool showFullImage;

  /// Cap for [showFullImage] so very tall portraits do not dominate the list.
  final double maxHeight;

  /// Floor for [showFullImage] so wide/short sources still get presence.
  final double minHeight;

  /// Hero tag shared by the list card, detail cover, and photo viewer.
  static String coverHeroTag(String tagId) => 'user_tag_cover_$tagId';

  /// Opens the cover in the same full-screen viewer used for post head images.
  static void openCoverViewer(
    BuildContext context, {
    required String tagId,
    required String tagName,
    required String? imageUrl,
  }) {
    final raw = imageUrl?.trim() ?? '';
    if (raw.isEmpty) return;
    final src = NetworkImageHelper.sanitizeMediaUrl(raw);
    if (src.isEmpty) return;
    final heroTag = coverHeroTag(tagId);
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ViewGalleryPage(
          media: [
            GalleryViewer.photoEntry(
              src: src,
              title: tagName,
              heroTag: heroTag,
            ),
          ],
          initialIndex: 0,
          postId: tagId,
          logPostView: false,
        ),
      ),
    );
  }

  @override
  State<UserTagGraphic> createState() => _UserTagGraphicState();
}

class _UserTagGraphicState extends State<UserTagGraphic> {
  bool _watchingSize = false;

  @override
  void didUpdateWidget(covariant UserTagGraphic oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.imageUrl != widget.imageUrl) {
      _watchingSize = false;
    }
  }

  void _watchSizeIfNeeded(String sanitizedUrl) {
    if (!widget.showFullImage || _watchingSize) return;
    if (CachedImageLoader.peekSize(sanitizedUrl) != null) return;
    _watchingSize = true;
    Future<void>(() async {
      for (var i = 0; i < 40; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 50));
        if (!mounted) return;
        if (CachedImageLoader.peekSize(sanitizedUrl) != null) {
          setState(() {});
          return;
        }
      }
    });
  }

  double _heightForWidth(double width, String sanitizedUrl) {
    final known = CachedImageLoader.sizeFor(sanitizedUrl);
    if (known != null && known.width > 0 && known.height > 0) {
      final natural = width * known.height / known.width;
      return natural.clamp(widget.minHeight, widget.maxHeight);
    }
    // Square placeholder until decode — ministry photos are often portrait/square.
    return width.clamp(widget.minHeight, widget.maxHeight);
  }

  @override
  Widget build(BuildContext context) {
    final raw = widget.imageUrl?.trim() ?? '';
    if (raw.isEmpty) return const SizedBox.shrink();

    final sanitized = NetworkImageHelper.sanitizeMediaUrl(raw);

    late final Widget image;
    if (widget.showFullImage) {
      _watchSizeIfNeeded(sanitized);
      image = LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          final height = _heightForWidth(width, sanitized);
          // Cover in an aspect-matched frame fills edge-to-edge with no side
          // bars; only very tall portraits (past [maxHeight]) lose a little top/bottom.
          return CachedImageWidget(
            imageUrl: sanitized,
            height: height,
            width: double.infinity,
            fit: BoxFit.cover,
            heroTag: widget.heroTag,
          );
        },
      );
    } else {
      image = CachedImageWidget(
        imageUrl: sanitized,
        height: widget.height,
        width: double.infinity,
        fit: widget.fit,
        heroTag: widget.heroTag,
      );
    }

    final clipped = ClipRRect(
      borderRadius: BorderRadius.circular(widget.borderRadius),
      child: image,
    );

    if (widget.onTap == null) return clipped;

    return GestureDetector(
      onTap: () {
        HapticFeedback.lightImpact();
        widget.onTap!();
      },
      behavior: HitTestBehavior.opaque,
      child: clipped,
    );
  }
}
