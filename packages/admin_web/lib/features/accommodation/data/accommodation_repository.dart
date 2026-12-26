import 'package:api_client/api_client.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_core/shared_core.dart';

import '../../auth/data/auth_repository.dart';

/// Repository that handles accommodation API calls.
class AccommodationRepository {
  const AccommodationRepository(this._client);

  final MyKizApiClient _client;

  /// Returns the current application window status.
  Future<bool> getWindowOpen() async {
    final data = await _client.getAccommodationSettings();
    return data['applications_open'] as bool;
  }

  /// Updates the application window status.
  Future<bool> updateWindowOpen({required bool open}) async {
    final data = await _client.updateAccommodationSettings(open: open);
    return data['applications_open'] as bool;
  }

  /// Returns all blocks.
  Future<List<Block>> listBlocks() => _client.listBlocks();

  /// Returns all blocks including inactive (admin structure view).
  Future<List<Block>> listStructure() =>
      _client.listBlocks(includeInactive: true);

  Future<Block> createBlock(String name) => _client.createBlock(name);

  Future<Block> updateBlock(String id, {String? name, bool? isActive}) =>
      _client.updateBlock(id, name: name, isActive: isActive);

  Future<Room> createRoom({
    required String blockId,
    required String roomNumber,
    required String roomType,
  }) =>
      _client.createRoom(
        blockId: blockId,
        roomNumber: roomNumber,
        roomType: roomType,
      );

  Future<Room> updateRoom(
    String id, {
    String? roomNumber,
    String? roomType,
    bool? isActive,
  }) =>
      _client.updateRoom(
        id,
        roomNumber: roomNumber,
        roomType: roomType,
        isActive: isActive,
      );

  /// Returns occupancy data (rooms with beds) for a block.
  Future<List<RoomOccupancy>> getOccupancy(String blockId) =>
      _client.getOccupancy(blockId);

  /// Returns a single application by id (admin can view any).
  Future<AccommodationApplication> getApplication(String id) =>
      _client.getApplication(id);

  /// Returns an application's fee ledger (deposit + monthly rent).
  Future<List<Fee>> fetchApplicationFees(String applicationId) =>
      _client.getApplicationFees(applicationId);

  /// Returns rooms for a block, optionally filtered by room type.
  /// Only includes rooms with at least one unoccupied bed.
  Future<List<Room>> listRooms({
    required String blockId,
    String? roomType,
  }) async {
    final rooms = await _client.listRooms(blockId: blockId, roomType: roomType);
    // Filter to rooms that have at least one available bed
    return rooms
        .where((r) => r.beds.any((b) => !b.isOccupied))
        .toList();
  }

  /// Approves an application by assigning the student to a room. The backend
  /// auto-claims a free bed in that room.
  Future<AccommodationApplication> approveApplication(
    String id, {
    required String roomId,
  }) =>
      _client.approveApplication(id, roomId: roomId);

  /// Checks in an application by UUID. Returns the updated application.
  Future<AccommodationApplication> checkIn(String applicationId) =>
      _client.checkIn(applicationId: applicationId);

  /// Checks out an application by UUID. Returns the updated application.
  Future<AccommodationApplication> checkOut(String applicationId) =>
      _client.checkOut(applicationId: applicationId);

  /// Mints a check-in/out QR token for an application.
  Future<CheckinTokenResponse> createCheckinToken({
    required String applicationId,
    required String action,
  }) =>
      _client.createCheckinToken(applicationId: applicationId, action: action);

  /// Returns a token's status: `pending`, `used`, or `expired`.
  Future<String> getCheckinTokenStatus(String token) =>
      _client.getCheckinTokenStatus(token);

  /// Rejects an application with a mandatory reason.
  Future<AccommodationApplication> rejectApplication(
    String id, {
    required String reason,
  }) =>
      _client.rejectApplication(id, reason: reason);

  /// Returns a paginated, filterable list of accommodation applications.
  Future<({List<AccommodationApplication> items, int total})> listApplications({
    String? status,
    int page = 1,
    int limit = 20,
  }) async {
    final response = await _client.listApplications(
      status: status,
      page: page,
      limit: limit,
    );
    final data = response['data'] as List<dynamic>? ?? [];
    final meta = response['meta'] as Map<String, dynamic>?;
    final total = meta?['totalItems'] as int? ?? data.length;
    final items = data
        .map((e) =>
            AccommodationApplication.fromJson(e as Map<String, dynamic>))
        .toList();
    return (items: items, total: total);
  }
}

/// Provider for the [AccommodationRepository].
final accommodationRepositoryProvider =
    Provider<AccommodationRepository>((ref) {
  final client = ref.watch(apiClientProvider);
  return AccommodationRepository(client);
});
