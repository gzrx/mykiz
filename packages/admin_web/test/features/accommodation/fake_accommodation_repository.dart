import 'package:api_client/api_client.dart';
import 'package:shared_core/shared_core.dart';

import 'package:admin_web/features/accommodation/data/accommodation_repository.dart';

/// Fake repository for testing the accommodation settings provider.
class FakeAccommodationRepository implements AccommodationRepository {
  bool windowOpen = false;
  bool shouldFail = false;
  AccommodationApplication? applicationDetail;
  bool detailShouldFail = false;
  List<Fee> applicationFees = const [];
  bool feesShouldFail = false;
  List<AccommodationApplication> applications = const [];

  @override
  Future<bool> getWindowOpen() async {
    if (shouldFail) {
      throw const ServerException(
        code: 'INTERNAL',
        message: 'Server error',
      );
    }
    return windowOpen;
  }

  @override
  Future<bool> updateWindowOpen({required bool open}) async {
    if (shouldFail) {
      throw const ServerException(
        code: 'INTERNAL',
        message: 'Could not save setting.',
      );
    }
    windowOpen = open;
    return windowOpen;
  }

  @override
  Future<List<Block>> listBlocks() async => [];

  @override
  Future<List<RoomOccupancy>> getOccupancy(String blockId) async => [];

  @override
  Future<AccommodationApplication> getApplication(String id) async {
    if (detailShouldFail) {
      throw const ServerException(code: 'INTERNAL', message: 'Server error');
    }
    final app = applicationDetail;
    if (app == null) {
      throw const ServerException(code: 'NOT_FOUND', message: 'Not found');
    }
    return app;
  }

  @override
  Future<List<Fee>> fetchApplicationFees(String applicationId) async {
    if (feesShouldFail) {
      throw const ServerException(code: 'INTERNAL', message: 'Server error');
    }
    return applicationFees;
  }

  @override
  Future<List<Room>> listRooms({required String blockId, String? roomType}) async => [];

  @override
  Future<AccommodationApplication> approveApplication(String id, {required String roomId}) =>
      throw UnimplementedError();

  @override
  Future<AccommodationApplication> checkIn(String applicationId) =>
      throw UnimplementedError();

  @override
  Future<AccommodationApplication> checkOut(String applicationId) =>
      throw UnimplementedError();

  @override
  Future<CheckinTokenResponse> createCheckinToken({
    required String applicationId,
    required String action,
  }) =>
      throw UnimplementedError();

  @override
  Future<String> getCheckinTokenStatus(String token) =>
      throw UnimplementedError();

  @override
  Future<AccommodationApplication> rejectApplication(String id, {required String reason}) =>
      throw UnimplementedError();

  @override
  Future<({List<AccommodationApplication> items, int total})> listApplications({
    String? status,
    int page = 1,
    int limit = 20,
  }) async => (items: applications, total: applications.length);

  @override
  Future<List<Block>> listStructure() async => [];

  @override
  Future<Block> createBlock(String name) => throw UnimplementedError();

  @override
  Future<Block> updateBlock(String id, {String? name, bool? isActive}) =>
      throw UnimplementedError();

  @override
  Future<Room> createRoom({
    required String blockId,
    required String roomNumber,
    required String roomType,
  }) =>
      throw UnimplementedError();

  @override
  Future<Room> updateRoom(
    String id, {
    String? roomNumber,
    String? roomType,
    bool? isActive,
  }) =>
      throw UnimplementedError();
}
