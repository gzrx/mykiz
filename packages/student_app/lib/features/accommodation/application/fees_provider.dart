import 'package:api_client/api_client.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_core/shared_core.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../auth/application/auth_provider.dart';

// ---------------------------------------------------------------------------
// Fees
// ---------------------------------------------------------------------------

/// Fetches the student's own fee ledger (due + history).
final myFeesProvider = FutureProvider<List<Fee>>((ref) async {
  final api = ref.watch(apiClientProvider);
  return api.getMyFees();
});

/// State for a fee-payment action (creating a checkout session + opening it).
class PayFeeState {
  const PayFeeState({this.isSubmitting = false, this.errorMessage});

  final bool isSubmitting;
  final String? errorMessage;
}

/// Creates a Stripe checkout session for a fee and opens it in the browser.
class PayFeeNotifier extends StateNotifier<PayFeeState> {
  PayFeeNotifier(this._api) : super(const PayFeeState());

  final MyKizApiClient _api;

  /// Requests a checkout URL for [feeId] and opens it externally.
  Future<void> payFee(String feeId) async {
    state = const PayFeeState(isSubmitting: true);
    try {
      final url = await _api.createFeeCheckout(feeId);
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
      state = const PayFeeState();
    } on ApiException catch (e) {
      state = PayFeeState(errorMessage: e.message);
    } catch (_) {
      state = const PayFeeState(
        errorMessage: 'Could not open the payment page.',
      );
    }
  }
}

/// Provider for fee payment actions. Reused by the Fees section, the
/// "Complete payment" status-card button, and the apply form's post-submit
/// checkout redirect — one code path opens the Stripe hosted checkout.
final payFeeProvider =
    StateNotifierProvider<PayFeeNotifier, PayFeeState>((ref) {
  final api = ref.watch(apiClientProvider);
  return PayFeeNotifier(api);
});
