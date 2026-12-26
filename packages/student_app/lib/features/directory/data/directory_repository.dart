import 'dart:typed_data';

import 'package:api_client/api_client.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_core/shared_core.dart';

import '../../auth/application/auth_provider.dart';

/// Read access to directory places for the student app.
class DirectoryRepository {
  const DirectoryRepository(this._client);

  final MyKizApiClient _client;

  Future<List<Place>> listPlaces({PlaceCategory? category}) =>
      _client.listPlaces(category: category);

  Future<Place> getPlace(String id) => _client.getPlace(id);

  Future<Uint8List> getImage(String key) => _client.getImage(key);
}

final directoryRepositoryProvider = Provider<DirectoryRepository>((ref) {
  return DirectoryRepository(ref.watch(apiClientProvider));
});
