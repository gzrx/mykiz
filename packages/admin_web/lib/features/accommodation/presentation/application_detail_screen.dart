import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_core/shared_core.dart';

import '../../../core/refresh/refresh_on_focus.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/kiz_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../application/application_detail_provider.dart';
import 'application_action_dialogs.dart';

/// Full read-only detail view for a single accommodation application.
class ApplicationDetailScreen extends ConsumerStatefulWidget {
  const ApplicationDetailScreen({required this.applicationId, super.key});

  final String applicationId;

  @override
  ConsumerState<ApplicationDetailScreen> createState() =>
      _ApplicationDetailScreenState();
}

class _ApplicationDetailScreenState
    extends ConsumerState<ApplicationDetailScreen>
    with RefreshOnFocus<ApplicationDetailScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref
          .read(applicationDetailProvider(widget.applicationId).notifier)
          .fetch();
    });
  }

  @override
  Future<void> onFocusRefresh() => ref
      .read(applicationDetailProvider(widget.applicationId).notifier)
      .fetch();

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(applicationDetailProvider(widget.applicationId));
    return Scaffold(
      appBar: AppBar(title: const Text('Application Detail')),
      body: state.isLoading && state.application == null
          ? const Center(child: CircularProgressIndicator())
          : state.errorMessage != null && state.application == null
              ? _Error(
                  message: state.errorMessage!,
                  onRetry: () => ref
                      .read(applicationDetailProvider(widget.applicationId)
                          .notifier)
                      .fetch(),
                )
              : state.application == null
                  ? const KizEmptyState(
                      icon: Icons.assignment_outlined,
                      title: 'Application not found.',
                    )
                  : _DetailBody(
                      application: state.application!,
                      fees: state.fees,
                    ),
    );
  }
}

class _DetailBody extends ConsumerWidget {
  const _DetailBody({required this.application, required this.fees});

  final AccommodationApplication application;
  final List<Fee> fees;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final (kind, label) = KizStatusMapper.accommodation(application.status);
    final a = application;
    return ListView(
      padding: const EdgeInsets.all(KizSpacing.base),
      children: [
        Row(
          children: [
            Expanded(
              child: InkWell(
                onTap: () =>
                    context.go(AppRoutes.studentDetailPath(a.studentId)),
                child: Text(
                  a.studentName ?? a.studentId,
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: KizColors.secondary,
                    decoration: TextDecoration.underline,
                  ),
                ),
              ),
            ),
            KizStatusTab(kind: kind, label: label),
          ],
        ),
        const SizedBox(height: KizSpacing.base),
        _row('Room type', RoomPricing.label(a.roomType)),
        _row('Submitted', formatMytDateTime(a.createdAt)),
        _row('Updated', formatMytDateTime(a.updatedAt)),
        if (a.tenancyStart != null)
          _row('Tenancy start', formatMytDate(a.tenancyStart!)),
        if (a.tenancyEnd != null)
          _row('Tenancy end', formatMytDate(a.tenancyEnd!)),
        if (a.assignedBlockName != null) ...[
          const Divider(height: KizSpacing.xl),
          _row('Block', a.assignedBlockName!),
          if (a.assignedRoomNumber != null) _row('Room', a.assignedRoomNumber!),
        ],
        const Divider(height: KizSpacing.xl),
        _FeesSection(fees: fees),
        if (a.status == 'rejected' && a.rejectionReason != null) ...[
          const SizedBox(height: KizSpacing.base),
          Text('Rejection reason',
              style: theme.textTheme.labelMedium
                  ?.copyWith(color: KizColors.error)),
          Text(a.rejectionReason!,
              style: theme.textTheme.bodyMedium
                  ?.copyWith(color: KizColors.error)),
        ],
        if (a.status == 'submitted') ...[
          const SizedBox(height: KizSpacing.xl),
          Row(
            children: [
              ElevatedButton(
                onPressed: () async {
                  final ok = await showApproveDialog(context, a);
                  if (ok == true) {
                    ref
                        .read(applicationDetailProvider(a.id).notifier)
                        .fetch();
                  }
                },
                child: const Text('Approve'),
              ),
              const SizedBox(width: KizSpacing.base),
              TextButton(
                style:
                    TextButton.styleFrom(foregroundColor: KizColors.error),
                onPressed: () async {
                  final ok = await showRejectDialog(context, a.id);
                  if (ok == true) {
                    ref
                        .read(applicationDetailProvider(a.id).notifier)
                        .fetch();
                  }
                },
                child: const Text('Reject'),
              ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _row(String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: KizSpacing.xs),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(width: 160, child: Text(label)),
            Expanded(child: Text(value)),
          ],
        ),
      );

}

const _monthNames = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

/// Human label for a fee ledger entry: "Deposit" or "Rent <Mon YYYY>".
String feeLabel(Fee fee) {
  if (fee.kind == 'deposit') return 'Deposit';
  final period = fee.periodMonth;
  if (period == null) return 'Monthly rent';
  return 'Rent ${_monthNames[period.month - 1]} ${period.year}';
}

/// (bucket, label) for a fee's payment status.
(KizStatusKind, String) feeStatusTab(Fee fee) => switch (fee.status) {
      'paid' => (KizStatusKind.done, 'Paid'),
      'refunded' => (KizStatusKind.blocked, 'Refunded'),
      _ => (KizStatusKind.fresh, 'Unpaid'),
    };

/// Fee ledger for the application: deposit + monthly rows with status badges.
class _FeesSection extends StatelessWidget {
  const _FeesSection({required this.fees});

  final List<Fee> fees;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Fees', style: theme.textTheme.titleMedium),
        const SizedBox(height: KizSpacing.xs),
        if (fees.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: KizSpacing.xs),
            child: Text('No fees yet.', style: theme.textTheme.bodyMedium),
          )
        else
          for (final fee in fees)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: KizSpacing.xs),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(feeLabel(fee)),
                        Text(
                          'RM${fee.amount.toStringAsFixed(2)}',
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  Builder(builder: (_) {
                    final (kind, label) = feeStatusTab(fee);
                    return KizStatusTab(kind: kind, label: label);
                  }),
                ],
              ),
            ),
      ],
    );
  }
}

class _Error extends StatelessWidget {
  const _Error({required this.message, required this.onRetry});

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
          Text(message,
              style: Theme.of(context)
                  .textTheme
                  .bodyMedium
                  ?.copyWith(color: KizColors.error),
              textAlign: TextAlign.center),
          const SizedBox(height: KizSpacing.base),
          ElevatedButton(onPressed: onRetry, child: const Text('Retry')),
        ],
      ),
    );
  }
}
