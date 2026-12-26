import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_core/shared_core.dart';

import '../../../core/refresh/refresh_on_focus.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/kiz_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../application/complaints_provider.dart';

/// Complaints list screen for Admin Web.
///
/// Shows all complaints in a responsive grid with image thumbnails, plus a
/// toolbar for searching, filtering by status / has-image, and sorting.
class ComplaintsScreen extends ConsumerStatefulWidget {
  const ComplaintsScreen({super.key});

  @override
  ConsumerState<ComplaintsScreen> createState() => _ComplaintsScreenState();
}

class _ComplaintsScreenState extends ConsumerState<ComplaintsScreen>
    with RefreshOnFocus<ComplaintsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(complaintsListProvider.notifier).fetchComplaints();
    });
  }

  @override
  Future<void> onFocusRefresh() =>
      ref.read(complaintsListProvider.notifier).fetchComplaints();

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(complaintsListProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Complaints')),
      body: Column(
        children: [
          _Toolbar(state: state),
          Expanded(child: _buildBody(state)),
          if (state.meta != null) _buildPaginationBar(state),
        ],
      ),
    );
  }

  Widget _buildBody(ComplaintsListState state) {
    if (state.isLoading && state.complaints.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (state.errorMessage != null && state.complaints.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 48, color: KizColors.error),
            const SizedBox(height: KizSpacing.base),
            Text(
              state.errorMessage!,
              style: const TextStyle(color: KizColors.error),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: KizSpacing.base),
            ElevatedButton(
              onPressed: () =>
                  ref.read(complaintsListProvider.notifier).fetchComplaints(),
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    if (state.complaints.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.inbox_outlined,
                size: 56, color: KizColors.onSurface.withValues(alpha: 0.3)),
            const SizedBox(height: KizSpacing.base),
            Text('No complaints match your filters.',
                style: KizFonts.display(fontSize: 18)),
          ],
        ),
      );
    }

    return GridView.builder(
      padding: const EdgeInsets.all(KizSpacing.base),
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 340,
        mainAxisExtent: 320,
        crossAxisSpacing: KizSpacing.base,
        mainAxisSpacing: KizSpacing.base,
      ),
      itemCount: state.complaints.length,
      itemBuilder: (context, index) {
        final complaint = state.complaints[index];
        return _ComplaintGridCard(
          complaint: complaint,
          onTap: () =>
              context.push(AppRoutes.complaintDetailPath(complaint.id)),
        );
      },
    );
  }

  Widget _buildPaginationBar(ComplaintsListState state) {
    final meta = state.meta!;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: KizSpacing.base,
        vertical: KizSpacing.sm,
      ),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: KizColors.border)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            'Page ${meta.currentPage} of ${meta.totalPages} '
            '(${meta.totalItems} total)',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          Row(
            children: [
              IconButton(
                icon: const Icon(Icons.chevron_left),
                onPressed: state.currentPage > 1
                    ? () =>
                        ref.read(complaintsListProvider.notifier).previousPage()
                    : null,
                tooltip: 'Previous page',
              ),
              IconButton(
                icon: const Icon(Icons.chevron_right),
                onPressed: state.currentPage < meta.totalPages
                    ? () => ref.read(complaintsListProvider.notifier).nextPage()
                    : null,
                tooltip: 'Next page',
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Search + filter + sort controls.
class _Toolbar extends ConsumerStatefulWidget {
  const _Toolbar({required this.state});
  final ComplaintsListState state;

  @override
  ConsumerState<_Toolbar> createState() => _ToolbarState();
}

class _ToolbarState extends ConsumerState<_Toolbar> {
  final _searchController = TextEditingController();
  Timer? _debounce;

  static const _statuses = <(String?, String)>[
    (null, 'All'),
    ('submitted', 'Submitted'),
    ('in_progress', 'In Progress'),
    ('resolved', 'Resolved'),
  ];

  @override
  void initState() {
    super.initState();
    _searchController.text = widget.state.query;
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      ref.read(complaintsListProvider.notifier).setQuery(value.trim());
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final notifier = ref.read(complaintsListProvider.notifier);

    return Container(
      padding: const EdgeInsets.all(KizSpacing.base),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: KizColors.border)),
      ),
      child: Wrap(
        spacing: KizSpacing.base,
        runSpacing: KizSpacing.sm,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          SizedBox(
            width: 280,
            child: TextField(
              controller: _searchController,
              onChanged: _onSearchChanged,
              decoration: InputDecoration(
                isDense: true,
                hintText: 'Search description or location',
                prefixIcon: const Icon(Icons.search, size: 20),
                suffixIcon: state.query.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.clear, size: 18),
                        onPressed: () {
                          _searchController.clear();
                          notifier.setQuery('');
                        },
                      ),
              ),
            ),
          ),
          for (final (value, label) in _statuses)
            ChoiceChip(
              label: Text(label),
              selected: state.statusFilter == value,
              onSelected: (_) => notifier.setStatusFilter(value),
            ),
          FilterChip(
            label: const Text('Has photo'),
            avatar: const Icon(Icons.photo_library_outlined, size: 16),
            selected: state.hasImageOnly,
            onSelected: notifier.setHasImageOnly,
          ),
          DropdownButton<String>(
            value: state.sort,
            underline: const SizedBox.shrink(),
            items: const [
              DropdownMenuItem(value: 'newest', child: Text('Newest first')),
              DropdownMenuItem(value: 'oldest', child: Text('Oldest first')),
              DropdownMenuItem(value: 'status', child: Text('By status')),
            ],
            onChanged: (value) {
              if (value != null) notifier.setSort(value);
            },
          ),
        ],
      ),
    );
  }
}

/// A grid card showing a complaint with a thumbnail.
class _ComplaintGridCard extends ConsumerWidget {
  const _ComplaintGridCard({required this.complaint, required this.onTap});

  final Complaint complaint;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final (kind, label) = KizStatusMapper.complaint(complaint.status);
    final category = ComplaintCategory.fromWire(complaint.category);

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
            _Thumbnail(complaint: complaint),
            Padding(
              padding: const EdgeInsets.all(KizSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      KizStatusTab(
                        kind: kind,
                        label: label,
                        color: KizStatusMapper.complaintColor(complaint.status),
                      ),
                      const Spacer(),
                      Text(
                        formatMytDate(complaint.createdAt),
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: KizColors.onSurface.withValues(alpha: 0.6),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: KizSpacing.sm),
                  Text(
                    complaint.location,
                    style: theme.textTheme.labelLarge,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: KizSpacing.xs),
                  Text(
                    complaint.description,
                    style: theme.textTheme.bodySmall,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: KizSpacing.sm),
                  Row(
                    children: [
                      Icon(Icons.category_outlined,
                          size: 14,
                          color: KizColors.onSurface.withValues(alpha: 0.6)),
                      const SizedBox(width: KizSpacing.xs),
                      Text(
                        category.label,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: KizColors.onSurface.withValues(alpha: 0.7),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The header thumbnail for a grid card: first image, or a placeholder.
class _Thumbnail extends ConsumerWidget {
  const _Thumbnail({required this.complaint});
  final Complaint complaint;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    const height = 150.0;
    if (complaint.imageKeys.isEmpty) {
      return Container(
        height: height,
        width: double.infinity,
        color: KizColors.background,
        child: Icon(Icons.image_not_supported_outlined,
            size: 36, color: KizColors.onSurface.withValues(alpha: 0.25)),
      );
    }

    final async = ref.watch(complaintImageProvider(complaint.imageKeys.first));
    return SizedBox(
      height: height,
      width: double.infinity,
      child: async.when(
        data: (bytes) => bytes == null
            ? const ColoredBox(
                color: KizColors.background,
                child:
                    Icon(Icons.broken_image_outlined, color: KizColors.border),
              )
            : Stack(
                fit: StackFit.expand,
                children: [
                  Image.memory(bytes, fit: BoxFit.cover),
                  if (complaint.imageKeys.length > 1)
                    Positioned(
                      right: KizSpacing.sm,
                      top: KizSpacing.sm,
                      child: _CountBadge(count: complaint.imageKeys.length),
                    ),
                ],
              ),
        loading: () => const ColoredBox(
          color: KizColors.background,
          child: Center(
              child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2))),
        ),
        error: (_, __) => const ColoredBox(
          color: KizColors.background,
          child: Icon(Icons.broken_image_outlined, color: KizColors.border),
        ),
      ),
    );
  }
}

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
