import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_core/shared_core.dart';

import '../../../core/refresh/refresh_on_focus.dart';
import '../../../core/theme/kiz_theme.dart';
import '../../../core/widgets/kiz_card.dart';
import '../../auth/application/auth_provider.dart';
import '../application/announcements_provider.dart';
import 'announcement_carousel.dart';

/// Announcement detail screen (read-only).
///
/// Displays the full title, body, createdAt, and updatedAt of an announcement.
class AnnouncementDetailScreen extends ConsumerStatefulWidget {
  const AnnouncementDetailScreen({
    super.key,
    required this.announcementId,
  });

  /// The UUID of the announcement to display.
  final String announcementId;

  @override
  ConsumerState<AnnouncementDetailScreen> createState() =>
      _AnnouncementDetailScreenState();
}

class _AnnouncementDetailScreenState
    extends ConsumerState<AnnouncementDetailScreen>
    with RefreshOnFocus<AnnouncementDetailScreen> {
  @override
  Future<void> onFocusRefresh() async {
    ref.invalidate(announcementDetailProvider(widget.announcementId));
  }

  @override
  Widget build(BuildContext context) {
    final announcementAsync = ref.watch(
      announcementDetailProvider(widget.announcementId),
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Announcement'),
      ),
      body: announcementAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => _buildError(context, ref, error),
        data: (announcement) => SingleChildScrollView(
          padding: const EdgeInsets.all(KizSpacing.base),
          child: KizCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (announcement.imageKeys.isNotEmpty) ...[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: AnnouncementCarousel(
                      imageKeys: announcement.imageKeys,
                      loadBytes: ref.read(apiClientProvider).getImage,
                    ),
                  ),
                  const SizedBox(height: KizSpacing.base),
                ],
                Text(
                  announcement.title,
                  style: KizFonts.display(fontSize: 24, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: KizSpacing.sm),
                _buildDateRow(
                  context,
                  label: 'Published',
                  date: announcement.createdAt,
                ),
                if (announcement.updatedAt != announcement.createdAt) ...[
                  const SizedBox(height: KizSpacing.xs),
                  _buildDateRow(
                    context,
                    label: 'Updated',
                    date: announcement.updatedAt,
                  ),
                ],
                const SizedBox(height: KizSpacing.base),
                const Divider(),
                const SizedBox(height: KizSpacing.base),
                Text(
                  announcement.body,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        height: 1.6,
                      ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDateRow(
    BuildContext context, {
    required String label,
    required DateTime date,
  }) {
    return Row(
      children: [
        Icon(
          Icons.schedule,
          size: 14,
          color: KizColors.onSurface.withValues(alpha: 0.6),
        ),
        const SizedBox(width: KizSpacing.xs),
        Text(
          '$label: ${formatMytDateTime(date)}',
          style: KizFonts.mono(
            fontSize: 12,
            color: KizColors.onSurface.withValues(alpha: 0.6),
          ),
        ),
      ],
    );
  }

  Widget _buildError(BuildContext context, WidgetRef ref, Object error) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(KizSpacing.xl),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.error_outline,
              size: 48,
              color: KizColors.error,
            ),
            const SizedBox(height: KizSpacing.base),
            Text(
              'Failed to load announcement',
              textAlign: TextAlign.center,
              style: TextStyle(color: KizColors.onSurface),
            ),
            const SizedBox(height: KizSpacing.base),
            ElevatedButton(
              onPressed: () {
                ref.invalidate(
                    announcementDetailProvider(widget.announcementId));
              },
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }
}
