import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_core/shared_core.dart';

import '../../../core/refresh/refresh_on_focus.dart';
import '../../../core/theme/kiz_theme.dart';
import '../../../core/widgets/kiz_code_tag.dart';
import '../../../core/widgets/kiz_status.dart';
import '../../accommodation/presentation/scan_screen.dart';
import '../application/booking_checkin_provider.dart';
import '../application/bookings_provider.dart';

/// Screen showing full booking details with cancel action.
class BookingDetailScreen extends ConsumerStatefulWidget {
  const BookingDetailScreen({super.key, required this.bookingId});

  final String bookingId;

  @override
  ConsumerState<BookingDetailScreen> createState() =>
      _BookingDetailScreenState();
}

class _BookingDetailScreenState extends ConsumerState<BookingDetailScreen>
    with RefreshOnFocus<BookingDetailScreen> {
  @override
  Future<void> onFocusRefresh() async {
    await ref.read(bookingsProvider.notifier).fetchActiveBookings();
    await ref.read(bookingsProvider.notifier).fetchHistory();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(bookingsProvider);
    // Find booking in active or history
    final booking = _findBooking(state);

    if (booking == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Booking')),
        body: const Center(child: Text('Booking not found')),
      );
    }

    final canCancel = _canCancel(booking);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Booking Details',
          style: KizFonts.display(fontSize: 20, color: Colors.white),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(KizSpacing.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Reference
            _DetailRow(
              label: 'Reference',
              valueWidget: KizCodeTag(booking.bookingReference),
            ),
            _DetailRow(
              label: 'Status',
              valueWidget: Builder(builder: (context) {
                final (kind, label) = KizStatusMapper.booking(booking.status);
                return KizStatusTab(kind: kind, label: label);
              }),
            ),
            _DetailRow(label: 'Date', value: formatMytDate(booking.bookingDate)),
            _DetailRow(
              label: 'Facility',
              value: booking.facilityName ?? booking.facilityId,
            ),
            _DetailRow(
              label: 'Slot',
              value: (booking.slotStartTime != null &&
                      booking.slotEndTime != null)
                  ? '${booking.slotStartTime} – ${booking.slotEndTime}'
                  : booking.slotConfigId,
            ),
            if (_canCheckIn(booking) && booking.slotStartTime != null)
              _DetailRow(
                label: 'Check-In',
                value: 'Scan the admin QR near your slot time '
                    '(${booking.slotStartTime}). The scanner shows when the '
                    'window opens or if it has passed.',
              ),
            if (booking.rejectionReason != null)
              _DetailRow(label: 'Rejection Reason', value: booking.rejectionReason!),
            const Spacer(),
            if (_canCheckIn(booking))
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () => _startCheckIn(context, ref),
                  icon: const Icon(Icons.qr_code_scanner),
                  label: const Text('Check In'),
                ),
              ),
            if (_canCheckIn(booking)) const SizedBox(height: KizSpacing.base),
            if (canCancel)
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () => _confirmCancel(context, ref, booking),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: KizColors.error,
                    side: const BorderSide(color: KizColors.error),
                  ),
                  child: const Text('Cancel Booking'),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Booking? _findBooking(BookingsState state) {
    for (final b in state.activeBookings) {
      if (b.id == widget.bookingId) return b;
    }
    for (final b in state.history) {
      if (b.id == widget.bookingId) return b;
    }
    return null;
  }

  bool _canCancel(Booking booking) {
    // Can cancel if confirmed and booking date is in the future (simplified 2h rule
    // ponytail: exact 2h check needs slot start time; simplified to just confirmed/pending status
    return booking.status == 'confirmed' || booking.status == 'pending';
  }

  bool _canCheckIn(Booking booking) {
    if (booking.status != 'confirmed') return false;
    final now = DateTime.now();
    final d = booking.bookingDate;
    return d.year == now.year && d.month == now.month && d.day == now.day;
  }

  Future<void> _startCheckIn(BuildContext context, WidgetRef ref) async {
    final scanned = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => ScanScreen(
          title: 'Check In',
          onRedeem: (raw) async {
            final notifier = ref.read(bookingCheckinRedeemProvider.notifier);
            await notifier.redeem(raw);
            final state = ref.read(bookingCheckinRedeemProvider);
            final err =
                state.isSuccess ? null : (state.errorMessage ?? 'Scan failed');
            notifier.reset();
            return err;
          },
        ),
      ),
    );
    if (scanned != true) return;
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Checked in')),
      );
      await ref.read(bookingsProvider.notifier).fetchActiveBookings();
    }
  }

  Future<void> _confirmCancel(
    BuildContext context,
    WidgetRef ref,
    Booking booking,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cancel Booking'),
        content: const Text('Are you sure you want to cancel this booking?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('No'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: KizColors.error,
              foregroundColor: Colors.white,
            ),
            child: const Text('Yes, Cancel'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;
    await ref.read(bookingsProvider.notifier).cancelBooking(booking.id);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Booking cancelled')),
      );
      Navigator.pop(context);
    }
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, this.value, this.valueWidget})
      : assert(
          value != null || valueWidget != null,
          'Either value or valueWidget must be provided',
        );

  final String label;
  final String? value;

  /// Optional widget to render in place of a plain [value] string — used
  /// for codes ([KizCodeTag]) and status ([KizStatusTab]).
  final Widget? valueWidget;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: KizSpacing.base),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 130,
            child: Text(
              label,
              style: GoogleFonts.poppins(
                fontSize: 14,
                color: KizColors.onSurface.withValues(alpha: 0.6),
              ),
            ),
          ),
          Expanded(
            child: valueWidget ??
                Text(
                  value!,
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: KizColors.onBackground,
                  ),
                ),
          ),
        ],
      ),
    );
  }
}
