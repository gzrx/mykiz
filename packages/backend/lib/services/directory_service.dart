import 'dart:typed_data';

import 'package:shared_core/shared_core.dart';

import 'database.dart';
import 'directory_exception.dart';
import 'image_storage_service.dart';

/// Validates place create/edit input. Returns `(error: null)` when valid.
({String? error}) validatePlaceInput({
  required String name,
  required String category,
  required String shortDescription,
  required String fullDescription,
  required double latitude,
  required double longitude,
}) {
  if (name.trim().isEmpty) return (error: 'Place name is required.');
  final known = PlaceCategory.values.map((c) => c.wire).toSet();
  if (!known.contains(category)) {
    return (error: 'Unknown category "$category".');
  }
  if (shortDescription.trim().isEmpty) {
    return (error: 'Short description is required.');
  }
  if (fullDescription.trim().isEmpty) {
    return (error: 'Full description is required.');
  }
  if (latitude < -90 || latitude > 90) {
    return (error: 'Latitude must be between -90 and 90.');
  }
  if (longitude < -180 || longitude > 180) {
    return (error: 'Longitude must be between -180 and 180.');
  }
  return (error: null);
}

/// Data access + business rules for the directory module.
class DirectoryService {
  const DirectoryService();

  /// Maps a `places` row (+ its images) to camelCase JSON for the API.
  Map<String, dynamic> _rowToJson(
    Map<String, dynamic> row,
    List<Map<String, dynamic>> images,
  ) {
    return {
      'id': row['id'].toString(),
      'name': row['name'],
      'category': row['category'],
      'shortDescription': row['short_description'],
      'fullDescription': row['full_description'],
      'amenities': (row['amenities'] as List).map((e) => e.toString()).toList(),
      'openingHours': row['opening_hours'],
      'contactPhone': row['contact_phone'],
      'contactWebsite': row['contact_website'],
      'latitude': (row['latitude'] as num).toDouble(),
      'longitude': (row['longitude'] as num).toDouble(),
      'coverObjectKey': row['cover_object_key'],
      'images': images,
      'isActive': row['is_active'],
      'position': row['position'],
      'createdAt': (row['created_at'] as DateTime).toIso8601String(),
      'updatedAt': (row['updated_at'] as DateTime).toIso8601String(),
    };
  }

  List<Map<String, dynamic>> _imagesFor(
    String placeId,
    List<Map<String, dynamic>> allImages,
  ) =>
      allImages
          .where((i) => i['place_id'].toString() == placeId)
          .map((i) => {
                'id': i['id'].toString(),
                'objectKey': i['object_key'],
                'position': i['position'],
              })
          .toList();

  Future<List<Map<String, dynamic>>> listPlaces({
    bool includeInactive = false,
    String? category,
  }) async {
    final where = <String>[];
    final params = <String, dynamic>{};
    if (!includeInactive) where.add('is_active = TRUE');
    if (category != null) {
      where.add('category = @category');
      params['category'] = category;
    }
    final clause = where.isEmpty ? '' : 'WHERE ${where.join(' AND ')}';
    final result = await Database.query(
      'SELECT * FROM places $clause ORDER BY position ASC, name ASC',
      parameters: params,
    );
    final rows = result.map((r) => r.toColumnMap()).toList();
    if (rows.isEmpty) return [];
    final ids = rows.map((r) => r['id'].toString()).toList();
    final imgResult = await Database.query(
      'SELECT * FROM place_images WHERE place_id = ANY(@ids) '
      'ORDER BY position ASC',
      parameters: {'ids': ids},
    );
    final imgs = imgResult.map((r) => r.toColumnMap()).toList();
    return rows
        .map((r) => _rowToJson(r, _imagesFor(r['id'].toString(), imgs)))
        .toList();
  }

  Future<Map<String, dynamic>> getPlace(
    String id, {
    bool includeInactive = false,
  }) async {
    final result = await Database.query(
      'SELECT * FROM places WHERE id = @id',
      parameters: {'id': id},
    );
    if (result.isEmpty) {
      throw const DirectoryException(
        code: 'NOT_FOUND',
        message: 'Place not found.',
        statusCode: 404,
      );
    }
    final row = result.first.toColumnMap();
    if (!includeInactive && row['is_active'] != true) {
      throw const DirectoryException(
        code: 'NOT_FOUND',
        message: 'Place not found.',
        statusCode: 404,
      );
    }
    final imgResult = await Database.query(
      'SELECT * FROM place_images WHERE place_id = @id ORDER BY position ASC',
      parameters: {'id': id},
    );
    final imgs = imgResult.map((r) => r.toColumnMap()).toList();
    return _rowToJson(row, _imagesFor(id, imgs));
  }

  Future<Map<String, dynamic>> createPlace({
    required String name,
    required String category,
    required String shortDescription,
    required String fullDescription,
    List<String> amenities = const [],
    String? openingHours,
    String? contactPhone,
    String? contactWebsite,
    required double latitude,
    required double longitude,
  }) async {
    final v = validatePlaceInput(
      name: name,
      category: category,
      shortDescription: shortDescription,
      fullDescription: fullDescription,
      latitude: latitude,
      longitude: longitude,
    );
    if (v.error != null) {
      throw DirectoryException(code: 'VALIDATION_ERROR', message: v.error!);
    }
    final result = await Database.query(
      'INSERT INTO places (name, category, short_description, full_description, '
      'amenities, opening_hours, contact_phone, contact_website, latitude, '
      'longitude) VALUES (@name, @category, @short, @full, @amenities, @hours, '
      '@phone, @website, @lat, @lng) RETURNING *',
      parameters: {
        'name': name.trim(),
        'category': category,
        'short': shortDescription.trim(),
        'full': fullDescription.trim(),
        'amenities': amenities,
        'hours': openingHours,
        'phone': contactPhone,
        'website': contactWebsite,
        'lat': latitude,
        'lng': longitude,
      },
    );
    return _rowToJson(result.first.toColumnMap(), const []);
  }

  Future<Map<String, dynamic>> updatePlace(
    String id, {
    String? name,
    String? category,
    String? shortDescription,
    String? fullDescription,
    List<String>? amenities,
    String? openingHours,
    String? contactPhone,
    String? contactWebsite,
    double? latitude,
    double? longitude,
    int? position,
  }) async {
    // Validate against the merged result of current + incoming values.
    final current = await getPlace(id, includeInactive: true);
    final v = validatePlaceInput(
      name: name ?? current['name'] as String,
      category: category ?? current['category'] as String,
      shortDescription:
          shortDescription ?? current['shortDescription'] as String,
      fullDescription: fullDescription ?? current['fullDescription'] as String,
      latitude: latitude ?? current['latitude'] as double,
      longitude: longitude ?? current['longitude'] as double,
    );
    if (v.error != null) {
      throw DirectoryException(code: 'VALIDATION_ERROR', message: v.error!);
    }
    final sets = <String>['updated_at = NOW()'];
    final params = <String, dynamic>{'id': id};
    void set(String col, String key, dynamic value) {
      sets.add('$col = @$key');
      params[key] = value;
    }

    if (name != null) set('name', 'name', name.trim());
    if (category != null) set('category', 'category', category);
    if (shortDescription != null) {
      set('short_description', 'short', shortDescription.trim());
    }
    if (fullDescription != null) {
      set('full_description', 'full', fullDescription.trim());
    }
    if (amenities != null) set('amenities', 'amenities', amenities);
    if (openingHours != null) set('opening_hours', 'hours', openingHours);
    if (contactPhone != null) set('contact_phone', 'phone', contactPhone);
    if (contactWebsite != null) {
      set('contact_website', 'website', contactWebsite);
    }
    if (latitude != null) set('latitude', 'lat', latitude);
    if (longitude != null) set('longitude', 'lng', longitude);
    if (position != null) set('position', 'position', position);

    await Database.query(
      'UPDATE places SET ${sets.join(', ')} WHERE id = @id',
      parameters: params,
    );
    return getPlace(id, includeInactive: true);
  }

  Future<void> setActive(String id, bool active) async {
    final result = await Database.query(
      'UPDATE places SET is_active = @active, updated_at = NOW() '
      'WHERE id = @id',
      parameters: {'id': id, 'active': active},
    );
    if (result.affectedRows == 0) {
      throw const DirectoryException(
        code: 'NOT_FOUND',
        message: 'Place not found.',
        statusCode: 404,
      );
    }
  }

  Future<Map<String, dynamic>> addImage(
    String placeId,
    Uint8List bytes,
    String mime, {
    bool asCover = false,
  }) async {
    // Ensure the place exists (throws NOT_FOUND otherwise).
    await getPlace(placeId, includeInactive: true);

    final key =
        await ImageStorageService().upload(bytes, mime, prefix: 'places');

    // Next position = max(existing) + 1.
    final posResult = await Database.query(
      'SELECT COALESCE(MAX(position) + 1, 0) AS next FROM place_images '
      'WHERE place_id = @id',
      parameters: {'id': placeId},
    );
    final nextPos = posResult.first.toColumnMap()['next'] as int;

    final inserted = await Database.query(
      'INSERT INTO place_images (place_id, object_key, position) '
      'VALUES (@id, @key, @pos) RETURNING id, object_key, position',
      parameters: {'id': placeId, 'key': key, 'pos': nextPos},
    );
    final row = inserted.first.toColumnMap();

    // Set as cover when asked, or when the place had no cover yet.
    final coverResult = await Database.query(
      'SELECT cover_object_key FROM places WHERE id = @id',
      parameters: {'id': placeId},
    );
    final currentCover = coverResult.first.toColumnMap()['cover_object_key'];
    if (asCover || currentCover == null) {
      await Database.query(
        'UPDATE places SET cover_object_key = @key, updated_at = NOW() '
        'WHERE id = @id',
        parameters: {'id': placeId, 'key': key},
      );
    }

    return {
      'id': row['id'].toString(),
      'objectKey': row['object_key'],
      'position': row['position'],
    };
  }

  Future<void> removeImage(String placeId, String imageId) async {
    final imgResult = await Database.query(
      'SELECT object_key FROM place_images WHERE id = @img AND place_id = @pid',
      parameters: {'img': imageId, 'pid': placeId},
    );
    if (imgResult.isEmpty) {
      throw const DirectoryException(
        code: 'NOT_FOUND',
        message: 'Image not found.',
        statusCode: 404,
      );
    }
    final key = imgResult.first.toColumnMap()['object_key'];

    await Database.query(
      'DELETE FROM place_images WHERE id = @img',
      parameters: {'img': imageId},
    );

    // If the removed image was the cover, reassign to the lowest remaining.
    final coverResult = await Database.query(
      'SELECT cover_object_key FROM places WHERE id = @pid',
      parameters: {'pid': placeId},
    );
    if (coverResult.first.toColumnMap()['cover_object_key'] == key) {
      final next = await Database.query(
        'SELECT object_key FROM place_images WHERE place_id = @pid '
        'ORDER BY position ASC LIMIT 1',
        parameters: {'pid': placeId},
      );
      final newCover =
          next.isEmpty ? null : next.first.toColumnMap()['object_key'];
      await Database.query(
        'UPDATE places SET cover_object_key = @key, updated_at = NOW() '
        'WHERE id = @pid',
        parameters: {'pid': placeId, 'key': newCover},
      );
    }
  }
}
