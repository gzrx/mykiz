import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_core/shared_core.dart';

import '../../../core/theme/kiz_theme.dart';

/// A single dashboard quick-view card: an image hero with a bottom gradient
/// scrim carrying the announcement title and date. Announcements without an
/// image fall back to a branded gradient fill. The whole card is tappable and
/// navigates to the announcement detail page.
class AnnouncementHeroCard extends StatelessWidget {
  const AnnouncementHeroCard({
    super.key,
    required this.announcement,
    required this.loadBytes,
  });

  final Announcement announcement;
  final Future<Uint8List> Function(String key) loadBytes;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => context.push('/announcements/${announcement.id}'),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Stack(
          fit: StackFit.expand,
          children: [
            _background(),
            _scrim(),
            _caption(context),
          ],
        ),
      ),
    );
  }

  Widget _background() {
    if (announcement.imageKeys.isEmpty) {
      return DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              KizColors.primary,
              KizColors.primary.withValues(alpha: 0.7),
            ],
          ),
        ),
      );
    }
    return FutureBuilder<Uint8List>(
      future: loadBytes(announcement.imageKeys.first),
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

  Widget _scrim() {
    return const DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.transparent, Colors.black87],
          stops: [0.45, 1.0],
        ),
      ),
    );
  }

  Widget _caption(BuildContext context) {
    return Align(
      alignment: Alignment.bottomLeft,
      child: Padding(
        padding: const EdgeInsets.all(KizSpacing.base),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              announcement.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: KizFonts.display(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: KizSpacing.xs),
            Text(
              formatMytDateTime(announcement.createdAt),
              style: KizFonts.mono(
                fontSize: 11,
                color: Colors.white.withValues(alpha: 0.85),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
