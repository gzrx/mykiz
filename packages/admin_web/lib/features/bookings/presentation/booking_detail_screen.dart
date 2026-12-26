import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_core/shared_core.dart';

import '../../../core/refresh/refresh_on_focus.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/kiz_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../application/bookings_provider.dart';
import 'booking_checkin_qr_dialog.dart';
import 'reject_booking_dialog.dart';

/// Admin booking detail: resolves facility name, links to the student profile,
/// and offers approve/reject or a QR check-in depending on status.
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
  Future<void> onFocusRefresh() =>
      ref.read(bookingsListProvider.notifier).fetch();

  @override
  Widget build(BuildContext context) {
    final listState = ref.watch(bookingsListProvider);
    final facilitiesState = ref.watch(facilitiesProvider);

    Booking? booking;
    for (final b in listState.bookings) {
      if (b.id == widget.bookingId) {
        booking = b;
        break;
      }
    }

    if (booking == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Booking')),
        body: const Center(
          child: Text('Booking not found. Return to the list.'),
        ),
      );
    }

    final b = booking;
    String? facilityName;
    for (final f in facilitiesState.facilities) {
      if (f.id == b.facilityId) {
        facilityName = f.name;
        break;
      }
    }
    final (kind, label) = KizStatusMapper.booking(b.status);
    final now = DateTime.now();
    final isToday = b.bookingDate.year == now.year &&
        b.bookingDate.month == now.month &&
        b.bookingDate.day == now.day;

    return Scaffold(
      appBar: AppBar(title: const Text('Booking Details')),
      body: ListView(
        padding: const EdgeInsets.all(KizSpacing.xl),
        children: [
          _row('Reference', KizCodeTag(b.bookingReference)),
          _row('Status', KizStatusTab(kind: kind, label: label)),
          _row(
            'Student',
            InkWell(
              onTap: () => context.go(AppRoutes.studentDetailPath(b.studentId)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    b.studentName ?? b.studentId,
                    style: const TextStyle(
                      color: KizColors.secondary,
                      decoration: TextDecoration.underline,
                    ),
                  ),
                  if (b.studentMatric != null)
                    Text(b.studentMatric!, style: KizFonts.mono(fontSize: 11)),
                ],
              ),
            ),
          ),
          _row('Facility', Text(b.facilityName ?? facilityName ?? b.facilityId)),
          _row(
            'Slot',
            (b.slotStartTime != null && b.slotEndTime != null)
                ? Text('${b.slotStartTime} – ${b.slotEndTime}')
                : _slotValue(ref, b.facilityId, b.slotConfigId),
          ),
          if (b.status == 'confirmed' && isToday && b.slotStartTime != null)
            _row('Check-In Window', _windowText(facilitiesState, b)),
          _row('Date', Text(formatMytDate(b.bookingDate))),
          if (b.rejectionReason != null)
            _row('Rejection Reason', Text(b.rejectionReason!)),
          const SizedBox(height: KizSpacing.xl),
          if (b.status == 'pending')
            Row(
              children: [
                FilledButton(
                  onPressed: () async {
                    await ref
                        .read(bookingsListProvider.notifier)
                        .approveBooking(b.id);
                  },
                  child: const Text('Approve'),
                ),
                const SizedBox(width: KizSpacing.base),
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: KizColors.error,
                  ),
                  onPressed: () => _showRejectDialog(context, ref, b.id),
                  child: const Text('Reject'),
                ),
              ],
            )
          else if (b.status == 'confirmed' && isToday)
            FilledButton.icon(
              onPressed: () async {
                final done = await showDialog<bool>(
                  context: context,
                  builder: (_) => BookingCheckinQrDialog(
                    bookingId: b.id,
                    studentName: b.studentName ?? 'Student',
                  ),
                );
                if (done == true) {
                  await ref.read(bookingsListProvider.notifier).fetch();
                }
              },
              icon: const Icon(Icons.qr_code_2),
              label: const Text('Show Check-In QR'),
            ),
        ],
      ),
    );
  }

  /// Resolves the booking's slot config to a "HH:MM – HH:MM" range, falling
  /// back to the raw id tag while slots load or if the slot is missing.
  Widget _slotValue(WidgetRef ref, String facilityId, String slotConfigId) {
    final slotsAsync = ref.watch(facilitySlotsProvider(facilityId));
    return slotsAsync.when(
      data: (slots) {
        for (final s in slots) {
          if (s.id == slotConfigId) {
            return Text('${_hhmm(s.startTime)} – ${_hhmm(s.endTime)}');
          }
        }
        return KizCodeTag(slotConfigId);
      },
      loading: () => const Text('Loading…'),
      error: (_, __) => KizCodeTag(slotConfigId),
    );
  }

  /// Trims a "HH:MM:SS" time string down to "HH:MM".
  String _hhmm(String time) => time.length >= 5 ? time.substring(0, 5) : time;

  /// Renders the check-in window (open/close) + current state for a confirmed
  /// booking today, using the facility's per-facility grace values.
  Widget _windowText(FacilitiesState facilitiesState, Booking b) {
    Facility? fac;
    for (final f in facilitiesState.facilities) {
      if (f.id == b.facilityId) { fac = f; break; }
    }
    if (fac == null || b.slotStartTime == null) return const Text('—');
    final sp = b.slotStartTime!.split(':');
    final start = DateTime(
      b.bookingDate.year, b.bookingDate.month, b.bookingDate.day,
      int.parse(sp[0]), int.parse(sp[1]),
    );
    final w = classifyCheckinWindow(
      slotStartMyt: start,
      graceBeforeMinutes: fac.graceBeforeMinutes,
      graceAfterMinutes: fac.graceAfterMinutes,
      nowMyt: toMyt(DateTime.now()),
    );
    String fmt(DateTime d) =>
        '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
    final label = switch (w.state) {
      CheckinWindowState.beforeOpen => 'Opens at ${fmt(w.opensAt)}',
      CheckinWindowState.open => 'Open now (until ${fmt(w.closesAt)})',
      CheckinWindowState.missed => 'Closed at ${fmt(w.closesAt)} — missed',
    };
    return Text('${fmt(w.opensAt)} – ${fmt(w.closesAt)}  ·  $label');
  }

  Widget _row(String label, Widget value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: KizSpacing.base),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 140,
            child: Text(
              label,
              style: const TextStyle(color: KizColors.onSurface),
            ),
          ),
          Expanded(child: value),
        ],
      ),
    );
  }

  Future<void> _showRejectDialog(
      BuildContext context, WidgetRef ref, String id) async {
    final reason = await RejectBookingDialog.show(context);
    if (reason == null) return;
    await ref.read(bookingsListProvider.notifier).rejectBooking(id, reason: reason);
  }
}
