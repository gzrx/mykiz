import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_core/shared_core.dart';

import '../../../core/refresh/refresh_on_focus.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/kiz_theme.dart';
import '../../../core/widgets/kiz_card.dart';
import '../../../core/widgets/kiz_status.dart';
import '../application/complaints_provider.dart';

/// Screen displaying the student's own complaints with status indicators.
class ComplaintsListScreen extends ConsumerStatefulWidget {
  const ComplaintsListScreen({super.key});

  @override
  ConsumerState<ComplaintsListScreen> createState() =>
      _ComplaintsListScreenState();
}

class _ComplaintsListScreenState extends ConsumerState<ComplaintsListScreen>
    with RefreshOnFocus<ComplaintsListScreen> {
  @override
  void initState() {
    super.initState();
    // Fetch complaints on first load.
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
      appBar: AppBar(
        title: Text(
          'My Complaints',
          style: GoogleFonts.leagueSpartan(
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      body: _buildBody(state),
      floatingActionButton: FloatingActionButton(
        onPressed: () => context.push(AppRoutes.complaintSubmit),
        backgroundColor: KizColors.primary,
        child: const Icon(Icons.add, color: KizColors.onBackground),
      ),
    );
  }

  Widget _buildBody(ComplaintsListState state) {
    if (state.isLoading && state.complaints.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (state.errorMessage != null && state.complaints.isEmpty) {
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
                state.errorMessage!,
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(
                  fontSize: 16,
                  color: KizColors.error,
                ),
              ),
              const SizedBox(height: KizSpacing.base),
              ElevatedButton(
                onPressed: () {
                  ref.read(complaintsListProvider.notifier).refresh();
                },
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    if (state.complaints.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(KizSpacing.xl),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.inbox_outlined,
                size: 64,
                color: KizColors.border,
              ),
              const SizedBox(height: KizSpacing.base),
              Text(
                'No complaints yet',
                style: KizFonts.display(fontSize: 22),
              ),
              const SizedBox(height: KizSpacing.sm),
              Text(
                'Tap + to submit a new complaint',
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  color: KizColors.onSurface.withValues(alpha: 0.6),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => ref.read(complaintsListProvider.notifier).refresh(),
      child: ListView.separated(
        padding: const EdgeInsets.all(KizSpacing.base),
        itemCount: state.complaints.length,
        separatorBuilder: (_, __) => const SizedBox(height: KizSpacing.md),
        itemBuilder: (context, index) {
          final complaint = state.complaints[index];
          return _ComplaintListTile(complaint: complaint);
        },
      ),
    );
  }
}

/// A single complaint list item showing description snippet, location,
/// status badge, and creation date.
class _ComplaintListTile extends StatelessWidget {
  const _ComplaintListTile({required this.complaint});

  final Complaint complaint;

  @override
  Widget build(BuildContext context) {
    final (kind, label) = KizStatusMapper.complaint(complaint.status);
    final statusColor = KizStatusMapper.complaintColor(complaint.status);
    final muted = KizColors.onSurface.withValues(alpha: 0.6);

    return KizCard(
      spineKind: kind,
      spineColor: statusColor,
      onTap: () => context.push('${AppRoutes.complaints}/${complaint.id}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top row: status badge (left) + date (right).
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              KizStatusTab(kind: kind, label: label, color: statusColor),
              const Spacer(),
              Icon(Icons.event_outlined, size: 13, color: muted),
              const SizedBox(width: KizSpacing.xs),
              Text(
                formatMytDate(complaint.createdAt),
                style: GoogleFonts.poppins(fontSize: 12, color: muted),
              ),
            ],
          ),
          const SizedBox(height: KizSpacing.md),

          // Description snippet (max 2 lines).
          Text(
            complaint.description,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.poppins(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              height: 1.35,
              color: KizColors.onBackground,
            ),
          ),
          const SizedBox(height: KizSpacing.md),

          // Bottom row: location (left, flexes) + photo count (right).
          Row(
            children: [
              Icon(Icons.location_on_outlined, size: 16, color: muted),
              const SizedBox(width: KizSpacing.xs),
              Expanded(
                child: Text(
                  complaint.location,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.poppins(
                    fontSize: 13,
                    color: KizColors.onSurface.withValues(alpha: 0.7),
                  ),
                ),
              ),
              if (complaint.imageKeys.isNotEmpty) ...[
                const SizedBox(width: KizSpacing.sm),
                Icon(Icons.photo_library_outlined, size: 14, color: muted),
                const SizedBox(width: KizSpacing.xs),
                Text(
                  '${complaint.imageKeys.length}',
                  style: GoogleFonts.poppins(fontSize: 12, color: muted),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
