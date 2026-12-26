import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_core/shared_core.dart';

import '../data/directory_repository.dart';

/// Selected category filter (null = All).
final selectedCategoryProvider = StateProvider<PlaceCategory?>((ref) => null);

/// Free-text name search query.
final placeSearchProvider = StateProvider<String>((ref) => '');

/// All active places for the current category filter.
final placesProvider = FutureProvider<List<Place>>((ref) async {
  final category = ref.watch(selectedCategoryProvider);
  final repo = ref.watch(directoryRepositoryProvider);
  return repo.listPlaces(category: category);
});

/// One place with full detail + images.
final placeDetailProvider =
    FutureProvider.family<Place, String>((ref, id) async {
  return ref.watch(directoryRepositoryProvider).getPlace(id);
});
