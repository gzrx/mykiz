import 'dart:typed_data';

import 'package:api_client/api_client.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_core/shared_core.dart';

import '../../auth/data/auth_repository.dart';

/// Full CRUD access to directory places for the admin app.
class DirectoryRepository {
  const DirectoryRepository(this._client);

  final MyKizApiClient _client;

  Future<List<Place>> listPlaces({bool includeInactive = true}) =>
      _client.listPlaces(includeInactive: includeInactive);

  Future<Place> getPlace(String id) => _client.getPlace(id);

  Future<Place> createPlace({
    required String name,
    required PlaceCategory category,
    required String shortDescription,
    required String fullDescription,
    List<String> amenities = const [],
    String? openingHours,
    String? contactPhone,
    String? contactWebsite,
    required double latitude,
    required double longitude,
  }) =>
      _client.createPlace(
        name: name,
        category: category,
        shortDescription: shortDescription,
        fullDescription: fullDescription,
        amenities: amenities,
        openingHours: openingHours,
        contactPhone: contactPhone,
        contactWebsite: contactWebsite,
        latitude: latitude,
        longitude: longitude,
      );

  Future<Place> updatePlace(
    String id, {
    String? name,
    PlaceCategory? category,
    String? shortDescription,
    String? fullDescription,
    List<String>? amenities,
    String? openingHours,
    String? contactPhone,
    String? contactWebsite,
    double? latitude,
    double? longitude,
  }) =>
      _client.updatePlace(
        id,
        name: name,
        category: category,
        shortDescription: shortDescription,
        fullDescription: fullDescription,
        amenities: amenities,
        openingHours: openingHours,
        contactPhone: contactPhone,
        contactWebsite: contactWebsite,
        latitude: latitude,
        longitude: longitude,
      );

  Future<void> softRemove(String id) => _client.softRemovePlace(id);
  Future<void> restore(String id) => _client.restorePlace(id);

  Future<PlaceImageRef> addImage(String id, PlaceImageUpload upload,
          {bool asCover = false}) =>
      _client.addPlaceImage(id, upload, asCover: asCover);

  Future<void> removeImage(String id, String imageId) =>
      _client.removePlaceImage(id, imageId);

  Future<Uint8List> getImage(String key) => _client.getImage(key);
}

final directoryRepositoryProvider = Provider<DirectoryRepository>((ref) {
  return DirectoryRepository(ref.watch(apiClientProvider));
});
