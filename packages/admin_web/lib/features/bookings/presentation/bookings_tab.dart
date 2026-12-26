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

/// Table cell showing a booking's student as a photo avatar beside name over
/// matric, falling back to the raw id when the joined identity is absent.
Widget _studentCell(BuildContext context, Booking booking) {
  final text = booking.studentName == null
      ? Text(booking.studentId)
      : Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(booking.studentName!),
            Text(
              booking.studentMatric ?? '',
              style: KizFonts.mono(fontSize: 11),
            ),
          ],
        );
  return InkWell(
    onTap: () => context.go(AppRoutes.studentDetailPath(booking.studentId)),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        KizPhotoAvatar(
          name: booking.studentName ?? '?',
          photoKey: booking.photoKey,
          radius: 16,
        ),
        const SizedBox(width: KizSpacing.sm),
        text,
      ],
    ),
  );
}

/// Tab displaying all bookings with filters and approve/reject actions.
class BookingsTab extends ConsumerStatefulWidget {
  const BookingsTab({super.key});

  @override
  ConsumerState<BookingsTab> createState() => _BookingsTabState();
}

class _BookingsTabState extends ConsumerState<BookingsTab>
    with RefreshOnFocus<BookingsTab> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(bookingsListProvider.notifier).fetch();
      ref.read(facilitiesProvider.notifier).fetch();
    });
  }

  @override
  Future<void> onFocusRefresh() =>
      ref.read(bookingsListProvider.notifier).fetch();

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(bookingsListProvider);
    final facilitiesState = ref.watch(facilitiesProvider);
    final theme = Theme.of(context);

    return Column(
      children: [
        // Filters row
        Padding(
          padding: const EdgeInsets.all(KizSpacing.base),
          child: Row(
            children: [
              // Facility filter
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: state.facilityFilter,
                  decoration: const InputDecoration(
                    labelText: 'Facility',
                    isDense: true,
                  ),
                  items: [
                    const DropdownMenuItem(value: null, child: Text('All')),
                    ...facilitiesState.facilities.map(
                      (f) => DropdownMenuItem(value: f.id, child: Text(f.name)),
                    ),
                  ],
                  onChanged: (v) =>
                      ref.read(bookingsListProvider.notifier).setFacilityFilter(v),
                ),
              ),
              const SizedBox(width: KizSpacing.base),
              // Status filter
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: state.statusFilter,
                  decoration: const InputDecoration(
                    labelText: 'Status',
                    isDense: true,
                  ),
                  items: const [
                    DropdownMenuItem(value: null, child: Text('All')),
                    DropdownMenuItem(value: 'pending', child: Text('Pending')),
                    DropdownMenuItem(
                        value: 'confirmed', child: Text('Confirmed')),
                    DropdownMenuItem(
                        value: 'cancelled', child: Text('Cancelled')),
                    DropdownMenuItem(
                        value: 'completed', child: Text('Completed')),
                    DropdownMenuItem(value: 'no_show', child: Text('No Show')),
                    DropdownMenuItem(
                        value: 'rejected', child: Text('Rejected')),
                  ],
                  onChanged: (v) =>
                      ref.read(bookingsListProvider.notifier).setStatusFilter(v),
                ),
              ),
              const SizedBox(width: KizSpacing.base),
              // Date range button
              OutlinedButton.icon(
                onPressed: () => _pickDateRange(context),
                icon: const Icon(Icons.date_range, size: 18),
                label: Text(
                  state.fromDate != null
                      ? '${state.fromDate} → ${state.toDate}'
                      : 'Date Range',
                ),
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        // Table
        Expanded(
          child: state.isLoading
              ? const Center(child: CircularProgressIndicator())
              : state.errorMessage != null
                  ? Center(
                      child: Text(
                        state.errorMessage!,
                        style: theme.textTheme.bodyMedium
                            ?.copyWith(color: KizColors.error),
                      ),
                    )
                  : state.bookings.isEmpty
                      ? const KizEmptyState(
                          icon: Icons.event_busy_outlined,
                          title: 'No bookings found.',
                          message: 'Try adjusting the filters above.',
                        )
                      : _buildTable(context, state, theme),
        ),
        // Pagination
        if (state.totalPages > 1)
          Container(
            padding: const EdgeInsets.all(KizSpacing.base),
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: KizColors.border)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  onPressed: state.page > 1
                      ? () => ref
                          .read(bookingsListProvider.notifier)
                          .goToPage(state.page - 1)
                      : null,
                  icon: const Icon(Icons.chevron_left),
                ),
                Text('Page ${state.page} of ${state.totalPages}'),
                IconButton(
                  onPressed: state.page < state.totalPages
                      ? () => ref
                          .read(bookingsListProvider.notifier)
                          .goToPage(state.page + 1)
                      : null,
                  icon: const Icon(Icons.chevron_right),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildTable(
      BuildContext context, BookingsListState state, ThemeData theme) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: SingleChildScrollView(
        child: DataTable(
          columns: const [
            DataColumn(label: Text('Reference')),
            DataColumn(label: Text('Student')),
            DataColumn(label: Text('Facility')),
            DataColumn(label: Text('Slot')),
            DataColumn(label: Text('Date')),
            DataColumn(label: Text('Status')),
            DataColumn(label: Text('Actions')),
          ],
          rows: state.bookings.map((booking) {
            final (kind, label) = KizStatusMapper.booking(booking.status);
            return DataRow(cells: [
              DataCell(
                Tooltip(
                  message: 'Open booking details',
                  child: InkWell(
                    onTap: () =>
                        context.push(AppRoutes.bookingDetailPath(booking.id)),
                    borderRadius: BorderRadius.circular(4),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        KizCodeTag(booking.bookingReference),
                        const SizedBox(width: KizSpacing.xs),
                        const Icon(
                          Icons.chevron_right,
                          size: 16,
                          color: KizColors.secondary,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              DataCell(_studentCell(context, booking)),
              DataCell(Text(booking.facilityName ?? booking.facilityId)),
              DataCell(Text(
                (booking.slotStartTime != null && booking.slotEndTime != null)
                    ? '${booking.slotStartTime} – ${booking.slotEndTime}'
                    : '—',
              )),
              DataCell(Text(formatMytDate(booking.bookingDate))),
              DataCell(KizStatusTab(kind: kind, label: label)),
              DataCell(_ActionButtons(booking: booking)),
            ]);
          }).toList(),
        ),
      ),
    );
  }

  Future<void> _pickDateRange(BuildContext context) async {
    final now = DateTime.now();
    final range = await showDateRangePicker(
      context: context,
      firstDate: now.subtract(const Duration(days: 365)),
      lastDate: now.add(const Duration(days: 365)),
    );
    if (range == null) return;
    final from = _toIso(range.start);
    final to = _toIso(range.end);
    ref.read(bookingsListProvider.notifier).setDateRange(from, to);
  }

  String _toIso(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }
}

class _ActionButtons extends ConsumerWidget {
  const _ActionButtons({required this.booking});

  final Booking booking;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (booking.status == 'pending') {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextButton(
            onPressed: () => ref
                .read(bookingsListProvider.notifier)
                .approveBooking(booking.id),
            child: const Text('Approve'),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: KizColors.error),
            onPressed: () => _showRejectDialog(context, ref),
            child: const Text('Reject'),
          ),
        ],
      );
    }

    // Confirmed bookings for today can be checked in on the spot via QR.
    final now = DateTime.now();
    final isToday = booking.bookingDate.year == now.year &&
        booking.bookingDate.month == now.month &&
        booking.bookingDate.day == now.day;
    if (booking.status == 'confirmed' && isToday) {
      return TextButton.icon(
        onPressed: () => _showCheckinQr(context, ref),
        icon: const Icon(Icons.qr_code_2, size: 18),
        label: const Text('Check-In'),
      );
    }

    return const SizedBox.shrink();
  }

  Future<void> _showCheckinQr(BuildContext context, WidgetRef ref) async {
    final done = await showDialog<bool>(
      context: context,
      builder: (_) => BookingCheckinQrDialog(
        bookingId: booking.id,
        studentName: booking.studentName ?? 'Student',
      ),
    );
    if (done == true) {
      await ref.read(bookingsListProvider.notifier).fetch();
    }
  }

  Future<void> _showRejectDialog(BuildContext context, WidgetRef ref) async {
    final reason = await RejectBookingDialog.show(context);
    if (reason == null) return;
    await ref
        .read(bookingsListProvider.notifier)
        .rejectBooking(booking.id, reason: reason);
  }
}
