import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_core/shared_core.dart';

import '../../../core/refresh/refresh_on_focus.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/kiz_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../application/accommodation_settings_provider.dart';
import '../application/applications_provider.dart';
import 'application_action_dialogs.dart';

/// Applications tab — filterable table with status, type, and lifestyle tag
/// filters (AND logic). Shows Approve/Reject actions only for submitted apps.
class ApplicationsTab extends ConsumerStatefulWidget {
  const ApplicationsTab({super.key});

  @override
  ConsumerState<ApplicationsTab> createState() => _ApplicationsTabState();
}

class _ApplicationsTabState extends ConsumerState<ApplicationsTab>
    with RefreshOnFocus<ApplicationsTab> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(applicationsProvider.notifier).fetch();
      ref.read(accommodationSettingsProvider.notifier).fetch();
    });
  }

  @override
  Future<void> onFocusRefresh() =>
      ref.read(applicationsProvider.notifier).fetch();

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(applicationsProvider);

    return Column(
      children: [
        const _WindowToggleCard(),
        _FiltersRow(state: state),
        const Divider(height: 1),
        Expanded(
          child: state.isLoading && state.applications.isEmpty
              ? const Center(child: CircularProgressIndicator())
              : state.errorMessage != null && state.applications.isEmpty
                  ? _ErrorView(
                      message: state.errorMessage!,
                      onRetry: () =>
                          ref.read(applicationsProvider.notifier).fetch(),
                    )
                  : state.applications.isEmpty
                      ? const KizEmptyState(
                          icon: Icons.assignment_outlined,
                          title: 'No applications found.',
                          message: 'Try adjusting the filters above.',
                        )
                      : _ApplicationsTable(state: state),
        ),
        if (state.totalPages > 1) _PaginationBar(state: state),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Filters
// ---------------------------------------------------------------------------

class _FiltersRow extends ConsumerWidget {
  const _FiltersRow({required this.state});

  final ApplicationsState state;

  static const _statuses = [
    'pending_payment',
    'submitted',
    'approved',
    'checked_in',
    'checked_out',
    'rejected',
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Padding(
      padding: const EdgeInsets.all(KizSpacing.base),
      child: Wrap(
        spacing: KizSpacing.base,
        runSpacing: KizSpacing.sm,
        children: [
          // Status filter
          SizedBox(
            width: 200,
            child: InputDecorator(
              decoration: const InputDecoration(
                labelText: 'Status',
                isDense: true,
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: state.statusFilter,
                  isDense: true,
                  isExpanded: true,
                  items: [
                    const DropdownMenuItem(value: null, child: Text('All')),
                    for (final s in _statuses)
                      DropdownMenuItem(value: s, child: Text(_formatStatus(s))),
                  ],
                  onChanged: (v) =>
                      ref.read(applicationsProvider.notifier).setStatusFilter(v),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _formatStatus(String s) => KizStatusMapper.accommodation(s).$2;
}

// ---------------------------------------------------------------------------
// Payment badge — derived from application status (deposit is paid before a
// student can reach `submitted`). For `rejected`, the list view has only the
// application status (no per-row fee fetch) and cannot confirm the Stripe
// refund actually succeeded (reject can leave the deposit `paid` if the
// refund call failed), so no payment badge is asserted here — the detail
// screen's fee ledger is the authoritative payment view.
// ---------------------------------------------------------------------------

/// (bucket, label) for the payment column derived from application status,
/// or `null` if the list doesn't have enough information to show one.
(KizStatusKind, String)? paymentBadge(String status) => switch (status) {
      'pending_payment' => (KizStatusKind.fresh, 'Awaiting payment'),
      'rejected' => null,
      _ => (KizStatusKind.done, 'Paid'),
    };

// ---------------------------------------------------------------------------
// Table
// ---------------------------------------------------------------------------

class _ApplicationsTable extends ConsumerWidget {
  const _ApplicationsTable({required this.state});

  final ApplicationsState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(KizSpacing.base),
      child: SizedBox(
        width: double.infinity,
        child: DataTable(
          columns: const [
            DataColumn(label: Text('')),
            DataColumn(label: Text('Student')),
            DataColumn(label: Text('Room type')),
            DataColumn(label: Text('Status')),
            DataColumn(label: Text('Payment')),
            DataColumn(label: Text('Date')),
            DataColumn(label: Text('Actions')),
          ],
          rows: [
            for (final app in state.applications)
              DataRow(cells: [
                DataCell(
                  IconButton(
                    tooltip: 'View detail',
                    icon: const Icon(Icons.open_in_new, size: 18),
                    onPressed: () =>
                        context.go(AppRoutes.applicationDetailPath(app.id)),
                  ),
                ),
                DataCell(
                  InkWell(
                    onTap: () => context
                        .go(AppRoutes.studentDetailPath(app.studentId)),
                    child: Text(
                      app.studentName ?? app.studentId,
                      style: const TextStyle(
                        color: KizColors.secondary,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                  ),
                ),
                DataCell(Text(RoomPricing.label(app.roomType))),
                DataCell(_buildStatusCell(app.status)),
                DataCell(_buildPaymentCell(app.status)),
                DataCell(Text(formatMytDate(app.createdAt))),
                DataCell(_ActionButtons(application: app)),
              ]),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusCell(String status) {
    final (kind, label) = KizStatusMapper.accommodation(status);
    return KizStatusTab(kind: kind, label: label);
  }

  Widget _buildPaymentCell(String status) {
    final badge = paymentBadge(status);
    if (badge == null) return const SizedBox.shrink();
    final (kind, label) = badge;
    return KizStatusTab(kind: kind, label: label);
  }
}

// ---------------------------------------------------------------------------
// Actions — Approve/Reject only for 'submitted' status
// ---------------------------------------------------------------------------

class _ActionButtons extends ConsumerWidget {
  const _ActionButtons({required this.application});

  final AccommodationApplication application;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // ponytail: Only show actions for submitted applications per Req 4.6
    if (application.status != 'submitted') return const SizedBox.shrink();

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        TextButton(
          onPressed: () => _showApproveDialog(context, ref),
          child: const Text('Approve'),
        ),
        const SizedBox(width: KizSpacing.xs),
        TextButton(
          style: TextButton.styleFrom(foregroundColor: KizColors.error),
          onPressed: () => _showRejectDialog(context, ref),
          child: const Text('Reject'),
        ),
      ],
    );
  }

  Future<void> _showApproveDialog(BuildContext context, WidgetRef ref) async {
    final result = await showApproveDialog(context, application);
    if (result == true) ref.read(applicationsProvider.notifier).fetch();
  }

  Future<void> _showRejectDialog(BuildContext context, WidgetRef ref) async {
    final result = await showRejectDialog(context, application.id);
    if (result == true) ref.read(applicationsProvider.notifier).fetch();
  }
}

// ---------------------------------------------------------------------------
// Pagination
// ---------------------------------------------------------------------------

class _PaginationBar extends ConsumerWidget {
  const _PaginationBar({required this.state});

  final ApplicationsState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        vertical: KizSpacing.sm,
        horizontal: KizSpacing.base,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          IconButton(
            onPressed: state.page > 1
                ? () => ref
                    .read(applicationsProvider.notifier)
                    .goToPage(state.page - 1)
                : null,
            icon: const Icon(Icons.chevron_left),
          ),
          Text('Page ${state.page} of ${state.totalPages}'),
          IconButton(
            onPressed: state.page < state.totalPages
                ? () => ref
                    .read(applicationsProvider.notifier)
                    .goToPage(state.page + 1)
                : null,
            icon: const Icon(Icons.chevron_right),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Error
// ---------------------------------------------------------------------------

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.error_outline, size: 48, color: KizColors.error),
          const SizedBox(height: KizSpacing.base),
          Text(
            message,
            style: Theme.of(context)
                .textTheme
                .bodyMedium
                ?.copyWith(color: KizColors.error),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: KizSpacing.base),
          ElevatedButton(onPressed: onRetry, child: const Text('Retry')),
        ],
      ),
    );
  }
}

/// Application-window open/closed toggle, relocated from the old Settings tab.
class _WindowToggleCard extends ConsumerWidget {
  const _WindowToggleCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(accommodationSettingsProvider);
    return Padding(
      padding: const EdgeInsets.symmetric(
          horizontal: KizSpacing.base, vertical: KizSpacing.sm),
      child: KizCard(
        padding: EdgeInsets.zero,
        child: SwitchListTile(
          title: const Text('Application Window'),
          subtitle: Text(
            state.isOpen
                ? 'Students can submit applications'
                : 'Applications are closed',
          ),
          value: state.isOpen,
          onChanged: state.isLoading
              ? null
              : (_) =>
                  ref.read(accommodationSettingsProvider.notifier).toggle(),
        ),
      ),
    );
  }
}
