import 'package:api_client/api_client.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/application/auth_provider.dart';

export 'fees_provider.dart';

// ---------------------------------------------------------------------------
// Application window provider
// ---------------------------------------------------------------------------

/// Fetches whether the application window is currently open.
final accommodationWindowProvider = FutureProvider<bool>((ref) async {
  final api = ref.watch(apiClientProvider);
  final data = await api.getAccommodationSettings();
  return data['applications_open'] == true ||
      data['applications_open'] == 'true';
});

// ---------------------------------------------------------------------------
// My applications (active + history)
// ---------------------------------------------------------------------------

/// Fetches the student's own applications: active list + history.
/// Used by status cards, history list, and duplicate-submission prevention.
final myAccommodationAppsProvider =
    FutureProvider<MyApplicationsResponse>((ref) async {
  final api = ref.watch(apiClientProvider);
  return api.getMyApplications();
});

// ---------------------------------------------------------------------------
// Submission state + notifier
// ---------------------------------------------------------------------------

/// State for application submission.
class AccommodationSubmissionState {
  const AccommodationSubmissionState({
    this.isSubmitting = false,
    this.isSuccess = false,
    this.depositFeeId,
    this.errorMessage,
  });

  final bool isSubmitting;
  final bool isSuccess;
  final String? depositFeeId;
  final String? errorMessage;
}

/// Notifier that handles monthly-room booking submission.
class AccommodationSubmissionNotifier
    extends StateNotifier<AccommodationSubmissionState> {
  AccommodationSubmissionNotifier(this._api)
      : super(const AccommodationSubmissionState());

  final MyKizApiClient _api;

  /// Submits a monthly-room booking application; on success the resulting
  /// state carries the unpaid deposit fee id so the caller can immediately
  /// open its Stripe checkout.
  Future<void> submitBooking({
    required String roomType,
    required DateTime tenancyStart,
    required DateTime tenancyEnd,
  }) async {
    state = const AccommodationSubmissionState(isSubmitting: true);
    try {
      final result = await _api.submitAccommodationApplication(
        roomType: roomType,
        tenancyStart: tenancyStart,
        tenancyEnd: tenancyEnd,
      );
      state = AccommodationSubmissionState(
        isSuccess: true,
        depositFeeId: result.depositFeeId,
      );
    } on ApiException catch (e) {
      state = AccommodationSubmissionState(errorMessage: e.message);
    } catch (_) {
      state = const AccommodationSubmissionState(
        errorMessage: 'An unexpected error occurred.',
      );
    }
  }

  /// Resets state for a new submission.
  void reset() => state = const AccommodationSubmissionState();
}

/// Provider for accommodation submission.
final accommodationSubmissionProvider = StateNotifierProvider<
    AccommodationSubmissionNotifier, AccommodationSubmissionState>((ref) {
  final api = ref.watch(apiClientProvider);
  return AccommodationSubmissionNotifier(api);
});

// ---------------------------------------------------------------------------
// Check-in/out token redemption
// ---------------------------------------------------------------------------

/// State for redeeming a scanned check-in/out QR token.
class CheckinRedeemState {
  const CheckinRedeemState({
    this.isSubmitting = false,
    this.isSuccess = false,
    this.errorMessage,
  });

  final bool isSubmitting;
  final bool isSuccess;
  final String? errorMessage;
}

/// Redeems a scanned token from the student's own session.
class CheckinRedeemNotifier extends StateNotifier<CheckinRedeemState> {
  CheckinRedeemNotifier(this._api) : super(const CheckinRedeemState());

  final MyKizApiClient _api;

  /// Redeems [token]; on success flips [CheckinRedeemState.isSuccess].
  Future<void> redeem(String token) async {
    state = const CheckinRedeemState(isSubmitting: true);
    try {
      await _api.redeemCheckinToken(token: token);
      state = const CheckinRedeemState(isSuccess: true);
    } on ForbiddenException {
      state = const CheckinRedeemState(
        errorMessage: 'This code does not belong to your application.',
      );
    } on NotFoundException {
      state = const CheckinRedeemState(
        errorMessage: 'This code is not valid.',
      );
    } on ApiException catch (e) {
      state = CheckinRedeemState(
        errorMessage: e.code == 'INVALID_TRANSITION'
            ? 'This code has expired or was already used.'
            : e.message,
      );
    } catch (_) {
      state = const CheckinRedeemState(
        errorMessage: 'An unexpected error occurred.',
      );
    }
  }

  /// Resets to idle for another scan.
  void reset() => state = const CheckinRedeemState();
}

/// Provider for token redemption.
final checkinRedeemProvider =
    StateNotifierProvider<CheckinRedeemNotifier, CheckinRedeemState>((ref) {
  final api = ref.watch(apiClientProvider);
  return CheckinRedeemNotifier(api);
});
