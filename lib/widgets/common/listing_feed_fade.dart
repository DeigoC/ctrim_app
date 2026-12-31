import 'package:flutter/material.dart';

/// 200 ms listing fade. Zero when the platform asks for reduced motion.
Duration listingFadeDuration(BuildContext context) {
  return MediaQuery.disableAnimationsOf(context)
      ? Duration.zero
      : const Duration(milliseconds: 200);
}

/// Fades the current sliver in when [motionKey] changes.
///
/// The first frame stays fully visible. A refresh that keeps the same
/// [motionKey] does not replay. One sliver, in place — never two copies.
class ListingFeedFade extends StatefulWidget {
  const ListingFeedFade({
    super.key,
    required this.motionKey,
    required this.sliver,
  });

  final String motionKey;
  final Widget sliver;

  @override
  State<ListingFeedFade> createState() => _ListingFeedFadeState();
}

class _ListingFeedFadeState extends State<ListingFeedFade>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
      value: 1,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _controller.duration = listingFadeDuration(context);
  }

  @override
  void didUpdateWidget(covariant ListingFeedFade oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.motionKey != widget.motionKey) {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SliverFadeTransition(
      opacity: _controller,
      sliver: widget.sliver,
    );
  }
}

/// Same contract as [ListingFeedFade] for a non-sliver list body.
class ListingFeedFadeBox extends StatefulWidget {
  const ListingFeedFadeBox({
    super.key,
    required this.motionKey,
    required this.child,
  });

  final String motionKey;
  final Widget child;

  @override
  State<ListingFeedFadeBox> createState() => _ListingFeedFadeBoxState();
}

class _ListingFeedFadeBoxState extends State<ListingFeedFadeBox>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
      value: 1,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _controller.duration = listingFadeDuration(context);
  }

  @override
  void didUpdateWidget(covariant ListingFeedFadeBox oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.motionKey != widget.motionKey) {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      key: const ValueKey<String>('listing-feed-fade-box'),
      opacity: _controller,
      child: widget.child,
    );
  }
}
