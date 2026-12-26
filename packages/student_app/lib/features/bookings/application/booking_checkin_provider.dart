import 'package:api_client/api_client.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/application/auth_provider.dart';

/// Result state for a single booking check-in redeem attempt.
class BookingCheckinRedeemState {
  const BookingCheckinRedeemState({
    this.isSuccess = false,
    this.errorMessage,
  });

  final bool isSuccess;
  final String? errorMessage;
}

/// Redeems a scanned booking check-in token via the API.
class BookingCheckinRedeemNotifier
    extends StateNotifier<BookingCheckinRedeemState> {
  BookingCheckinRedeemNotifier(this._client)
      : super(const BookingCheckinRedeemState());

  final MyKizApiClient _client;

  Future<void> redeem(String token) async {
    try {
      await _client.redeemBookingCheckinToken(token: token);
      state = const BookingCheckinRedeemState(isSuccess: true);
    } on ApiException catch (e) {
      state = BookingCheckinRedeemState(errorMessage: e.message);
    } catch (_) {
      state = const BookingCheckinRedeemState(
        errorMessage: 'An unexpected error occurred.',
      );
    }
  }

  void reset() => state = const BookingCheckinRedeemState();
}

final bookingCheckinRedeemProvider = StateNotifierProvider<
    BookingCheckinRedeemNotifier, BookingCheckinRedeemState>((ref) {
  final client = ref.watch(apiClientProvider);
  return BookingCheckinRedeemNotifier(client);
});
