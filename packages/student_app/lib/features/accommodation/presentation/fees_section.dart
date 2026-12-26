import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_core/shared_core.dart';

import '../../../core/theme/kiz_theme.dart';
import '../../../core/widgets/kiz_card.dart';
import '../../../core/widgets/kiz_status.dart';
import '../application/accommodation_provider.dart';

const _monthNames = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

/// Human label for a fee ledger entry: "Deposit" or "Rent <Mon YYYY>".
String feeLabel(Fee fee) {
  if (fee.kind == 'deposit') return 'Deposit';
  final period = fee.periodMonth;
  if (period == null) return 'Rent';
  return 'Rent ${_monthNames[period.month - 1]} ${period.year}';
}

/// "Due now" (unpaid) and "Payment history" (paid/refunded) fee lists.
/// Reused by the accommodation screen; watches [myFeesProvider] directly so
/// it stays in sync with the rest of the screen's refresh cycle.
class FeesSection extends ConsumerWidget {
  const FeesSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final feesAsync = ref.watch(myFeesProvider);

    ref.listen<PayFeeState>(payFeeProvider, (_, next) {
      if (next.errorMessage != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(next.errorMessage!)),
        );
      }
    });

    return feesAsync.when(
      loading: () => const Padding(
        padding: EdgeInsets.symmetric(vertical: KizSpacing.lg),
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (_, __) => Padding(
        padding: const EdgeInsets.symmetric(vertical: KizSpacing.md),
        child: Text('Could not load fees.',
            style: GoogleFonts.poppins(fontSize: 14, color: KizColors.error)),
      ),
      data: (fees) {
        final due = fees.where((f) => f.status == 'unpaid').toList();
        final history =
            fees.where((f) => f.status != 'unpaid').toList()
              ..sort((a, b) {
                final ad = a.paidAt ?? a.refundedAt ?? a.createdAt;
                final bd = b.paidAt ?? b.refundedAt ?? b.createdAt;
                return bd.compareTo(ad);
              });

        if (due.isEmpty && history.isEmpty) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: KizSpacing.md),
            child: Text('No fees yet.',
                style: GoogleFonts.poppins(
                    fontSize: 14, color: KizColors.onSurface)),
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (due.isNotEmpty) ...[
              _buildSubheader('Due now'),
              const SizedBox(height: KizSpacing.sm),
              ...due.map((fee) => Padding(
                    padding: const EdgeInsets.only(bottom: KizSpacing.sm),
                    child: _DueFeeCard(fee: fee),
                  )),
              const SizedBox(height: KizSpacing.base),
            ],
            if (history.isNotEmpty) ...[
              _buildSubheader('Payment history'),
              const SizedBox(height: KizSpacing.sm),
              ...history.map((fee) => Padding(
                    padding: const EdgeInsets.only(bottom: KizSpacing.sm),
                    child: _HistoryFeeCard(fee: fee),
                  )),
            ],
          ],
        );
      },
    );
  }

  Widget _buildSubheader(String title) => Text(
        title,
        style: GoogleFonts.poppins(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: KizColors.onBackground),
      );
}

class _DueFeeCard extends ConsumerWidget {
  const _DueFeeCard({required this.fee});
  final Fee fee;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final payState = ref.watch(payFeeProvider);
    return KizCard(
      spineKind: KizStatusKind.fresh,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(feeLabel(fee),
                    style: GoogleFonts.poppins(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: KizColors.onBackground)),
                const SizedBox(height: 2),
                Text('RM${fee.amount.toStringAsFixed(2)}',
                    style: GoogleFonts.poppins(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: KizColors.onBackground)),
              ],
            ),
          ),
          const SizedBox(width: KizSpacing.md),
          ElevatedButton(
            onPressed: payState.isSubmitting
                ? null
                : () => ref.read(payFeeProvider.notifier).payFee(fee.id),
            child: payState.isSubmitting
                ? const SizedBox(
                    height: 16,
                    width: 16,
                    child: CircularProgressIndicator(strokeWidth: 2))
                : Text('Pay RM${fee.amount.toStringAsFixed(0)}'),
          ),
        ],
      ),
    );
  }
}

class _HistoryFeeCard extends StatelessWidget {
  const _HistoryFeeCard({required this.fee});
  final Fee fee;

  @override
  Widget build(BuildContext context) {
    final kind =
        fee.status == 'refunded' ? KizStatusKind.blocked : KizStatusKind.done;
    final statusLabel = fee.status == 'refunded' ? 'Refunded' : 'Paid';
    final date = fee.paidAt ?? fee.refundedAt ?? fee.createdAt;
    return KizCard(
      spineKind: kind,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(feeLabel(fee),
                    style: GoogleFonts.poppins(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: KizColors.onBackground)),
                const SizedBox(height: 2),
                Text(
                  '${formatMytDate(date)} · RM${fee.amount.toStringAsFixed(2)}',
                  style: GoogleFonts.poppins(
                      fontSize: 13, color: KizColors.onSurface),
                ),
              ],
            ),
          ),
          KizStatusTab(kind: kind, label: statusLabel),
        ],
      ),
    );
  }
}
