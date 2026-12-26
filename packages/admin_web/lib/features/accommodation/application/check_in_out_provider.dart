import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_core/shared_core.dart';

import '../data/accommodation_repository.dart';

/// Students whose approved application is awaiting check-in.
final awaitingCheckInProvider =
    FutureProvider<List<AccommodationApplication>>((ref) async {
  final repo = ref.watch(accommodationRepositoryProvider);
  final result = await repo.listApplications(status: 'approved', limit: 100);
  return result.items;
});

/// Students currently checked in, awaiting check-out.
final awaitingCheckOutProvider =
    FutureProvider<List<AccommodationApplication>>((ref) async {
  final repo = ref.watch(accommodationRepositoryProvider);
  final result = await repo.listApplications(status: 'checked_in', limit: 100);
  return result.items;
});
