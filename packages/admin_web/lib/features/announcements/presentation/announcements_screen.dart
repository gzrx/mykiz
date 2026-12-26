import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_core/shared_core.dart';

import '../../../core/refresh/refresh_on_focus.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/kiz_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../application/announcements_provider.dart';

/// Announcements list screen for Admin Web.
///
/// Displays a paginated list of announcements with title, creation date,
/// and a body snippet. Provides navigation to create, view, and edit.
class AnnouncementsScreen extends ConsumerStatefulWidget {
  const AnnouncementsScreen({super.key});

  @override
  ConsumerState<AnnouncementsScreen> createState() =>
      _AnnouncementsScreenState();
}

class _AnnouncementsScreenState extends ConsumerState<AnnouncementsScreen>
    with RefreshOnFocus<AnnouncementsScreen> {
  @override
  void initState() {
    super.initState();
    // Fetch announcements on first load
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(announcementsListProvider.notifier).fetchAnnouncements();
    });
  }

  @override
  Future<void> onFocusRefresh() =>
      ref.read(announcementsListProvider.notifier).fetchAnnouncements();

  Future<void> _showDeleteDialog(Announcement announcement) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Announcement'),
        content: Text(
          'Are you sure you want to delete "${announcement.title}"? '
          'This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: KizColors.error,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      final success = await ref
          .read(announcementsListProvider.notifier)
          .deleteAnnouncement(announcement.id);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              success
                  ? 'Announcement deleted successfully.'
                  : 'Failed to delete announcement.',
            ),
            backgroundColor: success ? KizColors.navigationBar : KizColors.error,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(announcementsListProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Announcements'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: KizSpacing.base),
            child: ElevatedButton.icon(
              onPressed: () => context.push(AppRoutes.announcementCreate),
              icon: const Icon(Icons.add),
              label: const Text('New'),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          // Content area
          Expanded(
            child: _buildContent(state, theme),
          ),
          // Pagination controls
          if (state.meta != null) _buildPaginationControls(state, theme),
        ],
      ),
    );
  }

  Widget _buildContent(AnnouncementsListState state, ThemeData theme) {
    if (state.isLoading && state.announcements.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (state.errorMessage != null && state.announcements.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 48, color: KizColors.error),
            const SizedBox(height: KizSpacing.base),
            Text(
              state.errorMessage!,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: KizColors.error,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: KizSpacing.base),
            ElevatedButton(
              onPressed: () => ref
                  .read(announcementsListProvider.notifier)
                  .fetchAnnouncements(),
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    if (state.announcements.isEmpty) {
      return const KizEmptyState(
        icon: Icons.campaign_outlined,
        title: 'No announcements yet',
        message: 'Create your first announcement to get started.',
      );
    }

    return RefreshIndicator(
      onRefresh: () => ref
          .read(announcementsListProvider.notifier)
          .fetchAnnouncements(),
      child: GridView.builder(
        padding: const EdgeInsets.all(KizSpacing.base),
        gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent: 360,
          mainAxisExtent: 320,
          crossAxisSpacing: KizSpacing.base,
          mainAxisSpacing: KizSpacing.base,
        ),
        itemCount: state.announcements.length,
        itemBuilder: (context, index) {
          final announcement = state.announcements[index];
          return _AnnouncementCard(
            announcement: announcement,
            onTap: () => context.push(
              AppRoutes.announcementDetail(announcement.id),
            ),
            onDelete: () => _showDeleteDialog(announcement),
          );
        },
      ),
    );
  }

  Widget _buildPaginationControls(
    AnnouncementsListState state,
    ThemeData theme,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: KizSpacing.lg,
        vertical: KizSpacing.md,
      ),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: KizColors.border)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            '${state.totalItems} total announcements',
            style: theme.textTheme.bodySmall,
          ),
          Row(
            children: [
              IconButton(
                onPressed: state.currentPage > 1
                    ? () => ref
                        .read(announcementsListProvider.notifier)
                        .previousPage()
                    : null,
                icon: const Icon(Icons.chevron_left),
                tooltip: 'Previous page',
              ),
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: KizSpacing.sm),
                child: Text(
                  'Page ${state.currentPage} of ${state.totalPages}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              IconButton(
                onPressed: state.currentPage < state.totalPages
                    ? () => ref
                        .read(announcementsListProvider.notifier)
                        .nextPage()
                    : null,
                icon: const Icon(Icons.chevron_right),
                tooltip: 'Next page',
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Grid card displaying a single announcement: an image header (when present),
/// title, body snippet, date, and a photo-count indicator.
class _AnnouncementCard extends StatelessWidget {
  const _AnnouncementCard({
    required this.announcement,
    required this.onTap,
    required this.onDelete,
  });

  final Announcement announcement;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final snippet = announcement.body.length > 160
        ? '${announcement.body.substring(0, 160)}...'
        : announcement.body;
    final hasImages = announcement.imageKeys.isNotEmpty;
    final count = announcement.imageKeys.length;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(KizRadius.card),
      child: Container(
        decoration: BoxDecoration(
          color: KizColors.surface,
          borderRadius: BorderRadius.circular(KizRadius.card),
          border: Border.all(color: KizColors.cardBorder),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (hasImages)
              SizedBox(
                height: 150,
                width: double.infinity,
                child: KizNetworkImage(
                  objectKey: announcement.imageKeys.first,
                  overlay: count > 1
                      ? Align(
                          alignment: Alignment.topRight,
                          child: Padding(
                            padding: const EdgeInsets.all(KizSpacing.sm),
                            child: _CountBadge(count: count),
                          ),
                        )
                      : null,
                ),
              ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(KizSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            announcement.title,
                            style: theme.textTheme.titleMedium,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        InkWell(
                          onTap: onDelete,
                          borderRadius: BorderRadius.circular(20),
                          child: const Padding(
                            padding: EdgeInsets.all(4),
                            child: Icon(Icons.delete_outline,
                                size: 20, color: KizColors.error),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: KizSpacing.xs),
                    Expanded(
                      child: Text(
                        snippet,
                        style: theme.textTheme.bodySmall,
                        maxLines: hasImages ? 2 : 4,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(height: KizSpacing.sm),
                    Row(
                      children: [
                        Icon(Icons.calendar_today_outlined,
                            size: 13,
                            color: KizColors.onSurface.withValues(alpha: 0.6)),
                        const SizedBox(width: KizSpacing.xs),
                        Text(
                          formatMytDateTime(announcement.createdAt),
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: KizColors.onSurface.withValues(alpha: 0.6),
                          ),
                        ),
                        if (hasImages) ...[
                          const Spacer(),
                          Icon(Icons.photo_library_outlined,
                              size: 13,
                              color:
                                  KizColors.onSurface.withValues(alpha: 0.6)),
                          const SizedBox(width: KizSpacing.xs),
                          Text(
                            count == 1 ? '1' : '$count',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: KizColors.onSurface.withValues(alpha: 0.6),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Small dark pill showing an image count, stacked over a card thumbnail.
class _CountBadge extends StatelessWidget {
  const _CountBadge({required this.count});
  final int count;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.photo_library, size: 12, color: Colors.white),
          const SizedBox(width: 4),
          Text('$count',
              style: const TextStyle(color: Colors.white, fontSize: 11)),
        ],
      ),
    );
  }
}
