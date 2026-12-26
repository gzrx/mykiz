import 'package:api_client/api_client.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_core/shared_core.dart';

import '../data/accommodation_repository.dart';

/// State for a single application's detail view.
class ApplicationDetailState {
  const ApplicationDetailState({
    this.application,
    this.fees = const [],
    this.isLoading = false,
    this.errorMessage,
  });

  final AccommodationApplication? application;
  final List<Fee> fees;
  final bool isLoading;
  final String? errorMessage;

  ApplicationDetailState copyWith({
    AccommodationApplication? application,
    List<Fee>? fees,
    bool? isLoading,
    String? errorMessage,
  }) {
    return ApplicationDetailState(
      application: application ?? this.application,
      fees: fees ?? this.fees,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage,
    );
  }
}

/// Loads one application by id and exposes an imperative [fetch] so the detail
/// screen can refresh on focus/after approve-reject.
class ApplicationDetailNotifier extends StateNotifier<ApplicationDetailState> {
  ApplicationDetailNotifier(this._repository, this._id)
      : super(const ApplicationDetailState());

  final AccommodationRepository _repository;
  final String _id;

  Future<void> fetch() async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final app = await _repository.getApplication(_id);
      // Fees are best-effort: a missing/empty ledger must not blank the detail.
      var fees = const <Fee>[];
      try {
        fees = await _repository.fetchApplicationFees(_id);
      } catch (_) {
        fees = const [];
      }
      state = ApplicationDetailState(
        application: app,
        fees: fees,
        isLoading: false,
      );
    } on ApiException catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.message);
    } catch (_) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Failed to load application.',
      );
    }
  }
}

final applicationDetailProvider = StateNotifierProvider.family<
    ApplicationDetailNotifier, ApplicationDetailState, String>((ref, id) {
  final repository = ref.watch(accommodationRepositoryProvider);
  return ApplicationDetailNotifier(repository, id);
});
