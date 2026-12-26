import 'dart:typed_data';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/kiz_theme.dart';

/// Lets the [PageView] be dragged with a mouse (not just touch/trackpad), so
/// admins on desktop can swipe images by click-and-drag.
class _MouseDragScrollBehavior extends MaterialScrollBehavior {
  const _MouseDragScrollBehavior();

  @override
  Set<PointerDeviceKind> get dragDevices => {
        PointerDeviceKind.touch,
        PointerDeviceKind.mouse,
        PointerDeviceKind.trackpad,
        PointerDeviceKind.stylus,
      };
}

/// Instagram-style swipeable image carousel with a bottom dot indicator.
///
/// Renders nothing when [imageKeys] is empty. Hides the dot indicator when
/// there is a single image. Images are loaded as authenticated bytes via
/// [loadBytes]. Mirrors the student app carousel so admins preview images the
/// same way students see them.
class AnnouncementCarousel extends StatefulWidget {
  const AnnouncementCarousel({
    super.key,
    required this.imageKeys,
    required this.loadBytes,
    this.aspectRatio = 4 / 5,
  });

  final List<String> imageKeys;
  final Future<Uint8List> Function(String key) loadBytes;
  final double aspectRatio;

  @override
  State<AnnouncementCarousel> createState() => _AnnouncementCarouselState();
}

class _AnnouncementCarouselState extends State<AnnouncementCarousel> {
  final _pageController = PageController();
  int _current = 0;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.imageKeys.isEmpty) return const SizedBox.shrink();

    return AspectRatio(
      aspectRatio: widget.aspectRatio,
      child: Stack(
        alignment: Alignment.bottomCenter,
        children: [
          ScrollConfiguration(
            behavior: const _MouseDragScrollBehavior(),
            child: PageView.builder(
              controller: _pageController,
              itemCount: widget.imageKeys.length,
              onPageChanged: (i) => setState(() => _current = i),
              itemBuilder: (context, i) => _page(widget.imageKeys[i]),
            ),
          ),
          if (widget.imageKeys.length > 1)
            Padding(
              key: const ValueKey('carousel-dots'),
              padding: const EdgeInsets.only(bottom: KizSpacing.sm),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var i = 0; i < widget.imageKeys.length; i++)
                    Container(
                      key: ValueKey('dot-$i'),
                      width: 7,
                      height: 7,
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: i == _current
                            ? Colors.white
                            : Colors.white.withValues(alpha: 0.5),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _page(String key) {
    return FutureBuilder<Uint8List>(
      future: widget.loadBytes(key),
      builder: (context, snap) {
        if (snap.hasData) {
          return Image.memory(
            snap.data!,
            fit: BoxFit.cover,
            width: double.infinity,
          );
        }
        if (snap.hasError) {
          return const ColoredBox(
            color: Colors.black12,
            child: Center(child: Icon(Icons.broken_image_outlined)),
          );
        }
        return const ColoredBox(
          color: Colors.black12,
          child: Center(child: CircularProgressIndicator()),
        );
      },
    );
  }
}
