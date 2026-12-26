import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_core/shared_core.dart';

import '../data/directory_repository.dart';

class PlacesState {
  const PlacesState({
    this.places = const [],
    this.isLoading = false,
    this.errorMessage,
    this.includeInactive = true,
  });

  final List<Place> places;
  final bool isLoading;
  final String? errorMessage;
  final bool includeInactive;

  PlacesState copyWith({
    List<Place>? places,
    bool? isLoading,
    String? errorMessage,
    bool? includeInactive,
  }) =>
      PlacesState(
        places: places ?? this.places,
        isLoading: isLoading ?? this.isLoading,
        errorMessage: errorMessage,
        includeInactive: includeInactive ?? this.includeInactive,
      );
}

class PlacesNotifier extends StateNotifier<PlacesState> {
  PlacesNotifier(this._repo) : super(const PlacesState());

  final DirectoryRepository _repo;

  List<Place> _cache = const [];

  Future<void> fetch() async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final all = await _repo.listPlaces(includeInactive: true);
      _cache = all;
      final visible =
          state.includeInactive ? all : all.where((p) => p.isActive).toList();
      state = state.copyWith(places: visible, isLoading: false);
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
    }
  }

  void toggleInactive(bool include) {
    state = state.copyWith(
      includeInactive: include,
      places: include ? _cache : _cache.where((p) => p.isActive).toList(),
    );
  }

  Future<void> softRemove(String id) async {
    await _repo.softRemove(id);
    await fetch();
  }

  Future<void> restore(String id) async {
    await _repo.restore(id);
    await fetch();
  }
}

final placesProvider =
    StateNotifierProvider<PlacesNotifier, PlacesState>((ref) {
  return PlacesNotifier(ref.watch(directoryRepositoryProvider));
});
