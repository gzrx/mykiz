import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_core/shared_core.dart';

import '../../../core/refresh/refresh_on_focus.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/kiz_theme.dart';
import '../../../core/widgets/kiz_status.dart';
import '../application/complaints_provider.dart';

/// Read-only detail screen for a single complaint.
///
/// Displays full description, location, status, creation date,
/// and attached image (if present).
class ComplaintDetailScreen extends ConsumerStatefulWidget {
  const ComplaintDetailScreen({super.key, required this.complaintId});

  /// The UUID of the complaint to display.
  final String complaintId;

  @override
  ConsumerState<ComplaintDetailScreen> createState() =>
      _ComplaintDetailScreenState();
}

class _ComplaintDetailScreenState extends ConsumerState<ComplaintDetailScreen>
    with RefreshOnFocus<ComplaintDetailScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref
          .read(complaintDetailProvider.notifier)
          .fetchComplaint(widget.complaintId);
    });
  }

  @override
  Future<void> onFocusRefresh() => ref
      .read(complaintDetailProvider.notifier)
      .fetchComplaint(widget.complaintId);

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(complaintDetailProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Complaint Details',
          style: GoogleFonts.leagueSpartan(
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      body: _buildBody(state),
    );
  }

  Widget _buildBody(ComplaintDetailState state) {
    if (state.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (state.errorMessage != null) {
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
            ],
          ),
        ),
      );
    }

    final complaint = state.complaint;
    if (complaint == null) {
      return const Center(child: Text('Complaint not found'));
    }

    final (statusKind, statusLabel) =
        KizStatusMapper.complaint(complaint.status);
    final category = ComplaintCategory.fromWire(complaint.category);
    final isEditable = complaint.status == 'submitted';

    return SingleChildScrollView(
      padding: const EdgeInsets.all(KizSpacing.base),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Status and date header
          Container(
            padding: const EdgeInsets.all(KizSpacing.base),
            decoration: BoxDecoration(
              color: KizColors.surface,
              borderRadius: BorderRadius.circular(KizRadius.card),
              border: Border.all(color: KizColors.cardBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    KizStatusTab(
                      kind: statusKind,
                      label: statusLabel,
                      color: KizStatusMapper.complaintColor(complaint.status),
                    ),
                    Text(
                      formatMytDateTime(complaint.createdAt),
                      style: GoogleFonts.poppins(
                        fontSize: 13,
                        color: KizColors.onSurface.withValues(alpha: 0.6),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: KizSpacing.md),
                Row(
                  children: [
                    _CategoryChip(label: category.label),
                    if (isEditable) ...[
                      const Spacer(),
                      TextButton.icon(
                        onPressed: () => context.push(
                          AppRoutes.complaintEditPath(complaint.id),
                          extra: complaint,
                        ),
                        icon: const Icon(Icons.edit_outlined, size: 18),
                        label: const Text('Edit'),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: KizSpacing.xl),

          // Description section
          Text(
            'Description',
            style: GoogleFonts.poppins(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: KizColors.onBackground,
            ),
          ),
          const SizedBox(height: KizSpacing.sm),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(KizSpacing.base),
            decoration: BoxDecoration(
              color: KizColors.surface,
              borderRadius: BorderRadius.circular(KizRadius.card),
              border: Border.all(color: KizColors.cardBorder),
            ),
            child: Text(
              complaint.description,
              style: GoogleFonts.poppins(
                fontSize: 14,
                color: KizColors.onSurface,
                height: 1.5,
              ),
            ),
          ),
          const SizedBox(height: KizSpacing.xl),

          // Location section
          Text(
            'Location',
            style: GoogleFonts.poppins(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: KizColors.onBackground,
            ),
          ),
          const SizedBox(height: KizSpacing.sm),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(KizSpacing.base),
            decoration: BoxDecoration(
              color: KizColors.surface,
              borderRadius: BorderRadius.circular(KizRadius.card),
              border: Border.all(color: KizColors.cardBorder),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.location_on_outlined,
                  size: 20,
                  color: KizColors.onSurface.withValues(alpha: 0.6),
                ),
                const SizedBox(width: KizSpacing.sm),
                Expanded(
                  child: Text(
                    complaint.location,
                    style: GoogleFonts.poppins(
                      fontSize: 14,
                      color: KizColors.onSurface,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: KizSpacing.xl),

          // Resolution note (when resolved)
          if (complaint.status == 'resolved' &&
              complaint.resolutionNote != null &&
              complaint.resolutionNote!.isNotEmpty) ...[
            Text(
              'Resolution',
              style: GoogleFonts.poppins(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: KizColors.onBackground,
              ),
            ),
            const SizedBox(height: KizSpacing.sm),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(KizSpacing.base),
              decoration: BoxDecoration(
                color: KizColors.secondary.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(KizRadius.card),
                border: Border.all(
                  color: KizColors.secondary.withValues(alpha: 0.4),
                ),
              ),
              child: Text(
                complaint.resolutionNote!,
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  color: KizColors.onSurface,
                  height: 1.5,
                ),
              ),
            ),
            const SizedBox(height: KizSpacing.xl),
          ],

          // Image gallery (if present)
          if (complaint.imageKeys.isNotEmpty) ...[
            Text(
              complaint.imageKeys.length == 1
                  ? 'Attached Photo'
                  : 'Attached Photos (${complaint.imageKeys.length})',
              style: GoogleFonts.poppins(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: KizColors.onBackground,
              ),
            ),
            const SizedBox(height: KizSpacing.sm),
            for (final key in complaint.imageKeys) ...[
              _ComplaintImage(imageKey: key),
              const SizedBox(height: KizSpacing.sm),
            ],
          ],
        ],
      ),
    );
  }

}

/// A small pill showing the complaint category.
class _CategoryChip extends StatelessWidget {
  const _CategoryChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: KizSpacing.md,
        vertical: KizSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: KizColors.cork.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(KizRadius.input),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.category_outlined, size: 14, color: KizColors.cork),
          const SizedBox(width: KizSpacing.xs),
          Text(
            label,
            style: GoogleFonts.poppins(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: KizColors.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}

/// Widget that loads and displays a complaint image from the backend.
class _ComplaintImage extends ConsumerWidget {
  const _ComplaintImage({required this.imageKey});

  final String imageKey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final imageAsync = ref.watch(complaintImageProvider(imageKey));

    return imageAsync.when(
      data: (bytes) => ClipRRect(
        borderRadius: BorderRadius.circular(KizRadius.card),
        child: Image.memory(
          bytes,
          width: double.infinity,
          fit: BoxFit.cover,
        ),
      ),
      loading: () => Container(
        height: 200,
        decoration: BoxDecoration(
          color: KizColors.surface,
          borderRadius: BorderRadius.circular(KizRadius.card),
          border: Border.all(color: KizColors.cardBorder),
        ),
        child: const Center(child: CircularProgressIndicator()),
      ),
      error: (error, _) => Container(
        height: 200,
        decoration: BoxDecoration(
          color: KizColors.surface,
          borderRadius: BorderRadius.circular(KizRadius.card),
          border: Border.all(color: KizColors.cardBorder),
        ),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.broken_image_outlined,
                size: 40,
                color: KizColors.onSurface.withValues(alpha: 0.4),
              ),
              const SizedBox(height: KizSpacing.sm),
              Text(
                'Failed to load image',
                style: GoogleFonts.poppins(
                  fontSize: 13,
                  color: KizColors.onSurface.withValues(alpha: 0.6),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
