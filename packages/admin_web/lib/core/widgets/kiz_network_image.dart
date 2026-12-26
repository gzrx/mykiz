import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/auth/data/auth_repository.dart';
import '../theme/kiz_theme.dart';

/// App-wide cache of authenticated image bytes, keyed by storage object key.
///
/// This is a plain (non-autoDispose) family, so bytes fetched once are kept
/// for the app's lifetime and reused across every widget that requests the
/// same key. This stops grids and lists from re-downloading the same image
/// each time a tile scrolls back into view. Returns null on any failure.
final adminImageProvider =
    FutureProvider.family<Uint8List?, String>((ref, objectKey) async {
  try {
    return await ref.watch(apiClientProvider).getImage(objectKey);
  } catch (_) {
    return null;
  }
});

/// A cached network image loaded via [adminImageProvider]. Renders a
/// placeholder while loading or when [objectKey] is null/empty, and an error
/// glyph on failure. Fills its parent's box (wrap in a sized parent).
class KizNetworkImage extends ConsumerWidget {
  const KizNetworkImage({
    super.key,
    required this.objectKey,
    this.fit = BoxFit.cover,
    this.placeholderIcon = Icons.image_outlined,
    this.overlay,
  });

  final String? objectKey;
  final BoxFit fit;
  final IconData placeholderIcon;

  /// Optional widget stacked on top of the image (e.g. a count badge).
  final Widget? overlay;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final key = objectKey;
    if (key == null || key.isEmpty) return _placeholder();

    final async = ref.watch(adminImageProvider(key));
    return async.when(
      data: (bytes) {
        if (bytes == null) return _broken();
        final image = Image.memory(bytes, fit: fit, width: double.infinity);
        if (overlay == null) return image;
        return Stack(fit: StackFit.expand, children: [image, overlay!]);
      },
      loading: () => const ColoredBox(
        color: KizColors.background,
        child: Center(
          child: SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      ),
      error: (_, __) => _broken(),
    );
  }

  Widget _placeholder() => ColoredBox(
        color: KizColors.background,
        child: Icon(placeholderIcon,
            size: 36, color: KizColors.onSurface.withValues(alpha: 0.25)),
      );

  Widget _broken() => const ColoredBox(
        color: KizColors.background,
        child: Icon(Icons.broken_image_outlined, color: KizColors.border),
      );
}

/// Circular profile photo loaded (and cached) via [adminImageProvider], with
/// initials as the fallback while loading, when [photoKey] is null/empty, or
/// on error. Keeps every student photo across the app looking identical.
class KizPhotoAvatar extends ConsumerWidget {
  const KizPhotoAvatar({
    super.key,
    required this.name,
    required this.photoKey,
    this.radius = 26,
  });

  final String name;
  final String? photoKey;
  final double radius;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    Widget fallback() => CircleAvatar(
          radius: radius,
          backgroundColor: KizColors.cork.withValues(alpha: 0.25),
          child: Text(
            _initials(name),
            style: KizFonts.display(
                fontSize: radius * 0.7, fontWeight: FontWeight.w700),
          ),
        );

    final key = photoKey;
    if (key == null || key.isEmpty) return fallback();

    final async = ref.watch(adminImageProvider(key));
    return async.when(
      data: (bytes) => bytes == null
          ? fallback()
          : CircleAvatar(radius: radius, backgroundImage: MemoryImage(bytes)),
      loading: () => fallback(),
      error: (_, __) => fallback(),
    );
  }

  static String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return (parts.first[0] + parts.last[0]).toUpperCase();
  }
}
