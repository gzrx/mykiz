import 'package:api_client/api_client.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_core/shared_core.dart';

import '../../../core/refresh/refresh_on_focus.dart';
import '../../../core/theme/kiz_theme.dart';
import '../../../core/widgets/kiz_card.dart';
import '../../../core/widgets/kiz_code_tag.dart';
import '../../../core/widgets/kiz_status.dart';
import '../application/accommodation_provider.dart';
import 'fees_section.dart';
import 'room_content.dart';
import 'room_detail_screen.dart';
import 'scan_screen.dart';

/// Main accommodation screen: apply form + application status + fees +
/// history.
class AccommodationScreen extends ConsumerStatefulWidget {
  const AccommodationScreen({super.key});

  @override
  ConsumerState<AccommodationScreen> createState() =>
      _AccommodationScreenState();
}

class _AccommodationScreenState extends ConsumerState<AccommodationScreen>
    with RefreshOnFocus<AccommodationScreen> {
  @override
  Future<void> onFocusRefresh() async {
    ref.invalidate(myAccommodationAppsProvider);
    ref.invalidate(accommodationWindowProvider);
    ref.invalidate(myFeesProvider);
  }

  @override
  Widget build(BuildContext context) {
    final windowAsync = ref.watch(accommodationWindowProvider);
    return Scaffold(
      appBar: AppBar(
        title: Text('Accommodation',
            style: GoogleFonts.leagueSpartan(fontWeight: FontWeight.w600)),
      ),
      body: windowAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => const _StatusMessage(
            icon: Icons.wifi_off_rounded,
            message: 'Status could not be loaded. Please try again later.'),
        data: (isOpen) => _AccommodationBody(windowOpen: isOpen),
      ),
    );
  }
}

class _AccommodationBody extends ConsumerWidget {
  const _AccommodationBody({required this.windowOpen});
  final bool windowOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appsAsync = ref.watch(myAccommodationAppsProvider);
    return appsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (_, __) => const _StatusMessage(
          icon: Icons.error_outline,
          message: 'Could not load applications.'),
      data: (apps) => _buildContent(context, ref, apps),
    );
  }

  Widget _buildContent(
      BuildContext context, WidgetRef ref, MyApplicationsResponse apps) {
    final active = apps.active;
    final history = apps.history;
    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(myAccommodationAppsProvider);
        ref.invalidate(accommodationWindowProvider);
        ref.invalidate(myFeesProvider);
      },
      child: ListView(
        padding: const EdgeInsets.all(KizSpacing.base),
        children: [
          if (active.isNotEmpty) ...[
            _buildSectionHeader('Your Booking'),
            const SizedBox(height: KizSpacing.md),
            ...active.map((app) => Padding(
                  padding: const EdgeInsets.only(bottom: KizSpacing.md),
                  child: _ApplicationStatusCard(application: app),
                )),
            const SizedBox(height: KizSpacing.xl),
          ] else if (windowOpen) ...[
            _buildSectionHeader('Our Rooms'),
            const SizedBox(height: KizSpacing.md),
            ..._roomTypes.map((type) => Padding(
                  padding: const EdgeInsets.only(bottom: KizSpacing.md),
                  child: _RoomBrowseCard(roomType: type),
                )),
            const SizedBox(height: KizSpacing.xl),
          ] else ...[
            const _StatusMessage(
                icon: Icons.lock_outline_rounded,
                title: 'Applications are closed',
                message:
                    'The accommodation application window is currently closed. '
                    'Please check back when it reopens.'),
            const SizedBox(height: KizSpacing.xl),
          ],
          _buildSectionHeader('Fees'),
          const SizedBox(height: KizSpacing.md),
          const FeesSection(),
          const SizedBox(height: KizSpacing.xl),
          if (history.isNotEmpty) ...[
            _buildSectionHeader('History'),
            const SizedBox(height: KizSpacing.md),
            ...history.map((app) => Padding(
                  padding: const EdgeInsets.only(bottom: KizSpacing.md),
                  child: _ApplicationHistoryTile(application: app),
                )),
          ],
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Text(
      title,
      style: KizFonts.display(fontSize: 20),
    );
  }
}

// ---------------------------------------------------------------------------
// Apply form — room-type cards + tenancy dates
// ---------------------------------------------------------------------------

const _roomTypes = ['single', 'twin_sharing'];

class _RoomBrowseCard extends StatelessWidget {
  const _RoomBrowseCard({required this.roomType});

  final String roomType;

  @override
  Widget build(BuildContext context) {
    final label = RoomPricing.label(roomType);
    final rate = RoomPricing.monthlyRate(roomType);
    final hero = RoomContent.of(roomType).heroAsset;

    return InkWell(
      borderRadius: BorderRadius.circular(KizRadius.card),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => RoomDetailScreen(roomType: roomType),
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(KizRadius.card),
        child: AspectRatio(
          aspectRatio: 16 / 10,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Hero(
                tag: 'room-hero-$roomType',
                child: Image.asset(
                  hero,
                  fit: BoxFit.cover,
                  errorBuilder: (context, _, __) => Container(
                    color: KizColors.secondary.withValues(alpha: 0.12),
                    alignment: Alignment.center,
                    child: Icon(Icons.image_not_supported_outlined,
                        size: 40,
                        color: KizColors.secondary.withValues(alpha: 0.6)),
                  ),
                ),
              ),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.transparent, Colors.black54],
                    stops: [0.5, 1.0],
                  ),
                ),
              ),
              Positioned(
                left: KizSpacing.base,
                right: KizSpacing.base,
                bottom: KizSpacing.base,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(label,
                              style: KizFonts.display(
                                  fontSize: 22, color: Colors.white)),
                          const SizedBox(height: 2),
                          Text.rich(TextSpan(children: [
                            TextSpan(
                              text: 'RM${rate.toStringAsFixed(0)}',
                              style: GoogleFonts.poppins(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white),
                            ),
                            TextSpan(
                              text: '/month',
                              style: GoogleFonts.poppins(
                                  fontSize: 12,
                                  color: Colors.white
                                      .withValues(alpha: 0.85)),
                            ),
                          ])),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right,
                        color: Colors.white, size: 28),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Status card for the active application
// ---------------------------------------------------------------------------

class _ApplicationStatusCard extends ConsumerWidget {
  const _ApplicationStatusCard({required this.application});
  final AccommodationApplication application;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (kind, label) = KizStatusMapper.accommodation(application.status);
    final feesAsync = ref.watch(myFeesProvider);
    final payState = ref.watch(payFeeProvider);

    ref.listen<PayFeeState>(payFeeProvider, (_, next) {
      if (next.errorMessage != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(next.errorMessage!)),
        );
      }
    });

    String? depositFeeId;
    if (application.status == 'pending_payment') {
      feesAsync.whenData((fees) {
        for (final fee in fees) {
          if (fee.applicationId == application.id &&
              fee.kind == 'deposit' &&
              fee.status == 'unpaid') {
            depositFeeId = fee.id;
          }
        }
      });
    }

    return KizCard(
      spineKind: kind,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(RoomPricing.label(application.roomType),
                  style: GoogleFonts.poppins(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: KizColors.onBackground)),
              KizStatusTab(kind: kind, label: label),
            ],
          ),
          const SizedBox(height: KizSpacing.md),
          _buildInfoRow(Icons.calendar_today_outlined,
              'Submitted ${formatMytDate(application.createdAt)}'),
          if (application.tenancyStart != null &&
              application.tenancyEnd != null) ...[
            const SizedBox(height: KizSpacing.xs),
            _buildInfoRow(
              Icons.date_range_outlined,
              '${formatMytDate(application.tenancyStart!)} - '
              '${formatMytDate(application.tenancyEnd!)}',
            ),
          ],
          if (_showAssignment(application.status)) ...[
            const SizedBox(height: KizSpacing.sm),
            Wrap(
              spacing: KizSpacing.sm,
              runSpacing: KizSpacing.sm,
              children: [
                if (application.assignedBlockName != null)
                  KizCodeTag('Block ${application.assignedBlockName}'),
                if (application.assignedRoomNumber != null)
                  KizCodeTag('Room ${application.assignedRoomNumber}'),
              ],
            ),
          ],
          if (application.status == 'pending_payment' &&
              depositFeeId != null) ...[
            const SizedBox(height: KizSpacing.lg),
            SizedBox(
              height: kMinTouchTarget,
              child: ElevatedButton.icon(
                onPressed: payState.isSubmitting
                    ? null
                    : () => ref
                        .read(payFeeProvider.notifier)
                        .payFee(depositFeeId!),
                icon: payState.isSubmitting
                    ? const SizedBox(
                        height: 16,
                        width: 16,
                        child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.payment),
                label: const Text('Complete payment'),
              ),
            ),
          ],
          if (_showScanButton(application.status)) ...[
            const SizedBox(height: KizSpacing.lg),
            SizedBox(
              height: kMinTouchTarget,
              child: ElevatedButton.icon(
                onPressed: () => _openScanner(context),
                icon: const Icon(Icons.qr_code_scanner),
                label: Text(
                  application.status == 'approved'
                      ? 'Scan to check in'
                      : 'Scan to check out',
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  bool _showAssignment(String s) =>
      s == 'approved' || s == 'checked_in' || s == 'checked_out';

  bool _showScanButton(String s) => s == 'approved' || s == 'checked_in';

  void _openScanner(BuildContext context) {
    final title = application.status == 'approved' ? 'Check In' : 'Check Out';
    Navigator.of(context).push(
      MaterialPageRoute<bool>(
        builder: (_) => ScanScreen(title: title),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// History tile (read-only)
// ---------------------------------------------------------------------------

class _ApplicationHistoryTile extends StatelessWidget {
  const _ApplicationHistoryTile({required this.application});
  final AccommodationApplication application;

  @override
  Widget build(BuildContext context) {
    final (kind, label) = KizStatusMapper.accommodation(application.status);
    return KizCard(
      spineKind: kind,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(RoomPricing.label(application.roomType),
                  style: GoogleFonts.poppins(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: KizColors.onBackground)),
              KizStatusTab(kind: kind, label: label),
            ],
          ),
          const SizedBox(height: KizSpacing.sm),
          _buildInfoRow(Icons.calendar_today_outlined,
              formatMytDate(application.createdAt)),
          if (application.status == 'rejected' &&
              application.rejectionReason != null) ...[
            const SizedBox(height: KizSpacing.sm),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.info_outline, size: 16, color: KizColors.error),
                const SizedBox(width: KizSpacing.sm),
                Expanded(
                  child: Text(application.rejectionReason!,
                      style: GoogleFonts.poppins(
                          fontSize: 13, color: KizColors.error)),
                ),
              ],
            ),
          ],
          if (application.status == 'checked_out' &&
              application.assignedBlockName != null) ...[
            const SizedBox(height: KizSpacing.sm),
            Wrap(
              spacing: KizSpacing.sm,
              runSpacing: KizSpacing.sm,
              children: [
                KizCodeTag('Block ${application.assignedBlockName}'),
                KizCodeTag(
                    'Room ${application.assignedRoomNumber ?? "-"}'),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Shared widgets / helpers
// ---------------------------------------------------------------------------

class _StatusMessage extends StatelessWidget {
  const _StatusMessage({
    required this.icon,
    required this.message,
    this.title,
  });
  final IconData icon;
  final String message;
  final String? title;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(KizSpacing.xxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48,
                color: KizColors.onSurface.withValues(alpha: 0.4)),
            const SizedBox(height: KizSpacing.base),
            if (title != null) ...[
              Text(title!,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.poppins(
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                      color: KizColors.onBackground)),
              const SizedBox(height: KizSpacing.sm),
            ],
            Text(message,
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(
                    fontSize: 15, color: KizColors.onSurface)),
          ],
        ),
      ),
    );
  }
}

Widget _buildInfoRow(IconData icon, String label) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Icon(icon, size: 16, color: KizColors.onSurface.withValues(alpha: 0.6)),
          const SizedBox(width: KizSpacing.sm),
          Expanded(
            child: Text(label,
                style: GoogleFonts.poppins(
                    fontSize: 13, color: KizColors.onSurface)),
          ),
        ],
      ),
    );
