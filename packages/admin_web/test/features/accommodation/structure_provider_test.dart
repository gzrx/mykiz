import 'package:admin_web/features/accommodation/application/structure_provider.dart';
import 'package:admin_web/features/accommodation/data/accommodation_repository.dart';
import 'package:api_client/api_client.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_core/shared_core.dart';

class _FakeRepo implements AccommodationRepository {
  _FakeRepo(this._blocks);
  List<Block> _blocks;
  bool throwOnMutate = false;

  @override
  Future<List<Block>> listStructure() async => _blocks;

  @override
  Future<Block> createBlock(String name) async {
    if (throwOnMutate) {
      throw const ConflictException(code: 'DUPLICATE_NAME', message: 'boom');
    }
    final b = Block(id: 'new', name: name);
    _blocks = [..._blocks, b];
    return b;
  }

  @override
  Future<Block> updateBlock(String id, {String? name, bool? isActive}) async =>
      _blocks.firstWhere((b) => b.id == id);

  @override
  Future<Room> createRoom({
    required String blockId,
    required String roomNumber,
    required String roomType,
  }) async =>
      Room(
          id: 'r',
          blockId: blockId,
          roomNumber: roomNumber,
          roomType: roomType);

  @override
  Future<Room> updateRoom(String id,
          {String? roomNumber, String? roomType, bool? isActive}) async =>
      Room(id: id, blockId: 'b', roomNumber: '1', roomType: 'single');

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

void main() {
  ProviderContainer containerWith(_FakeRepo repo) => ProviderContainer(
        overrides: [
          accommodationRepositoryProvider.overrideWithValue(repo),
        ],
      );

  test('fetch loads blocks', () async {
    final repo = _FakeRepo([const Block(id: 'a', name: 'Block A')]);
    final container = containerWith(repo);
    addTearDown(container.dispose);

    await container.read(structureProvider.notifier).fetch();
    final state = container.read(structureProvider);
    expect(state.blocks.map((b) => b.name), ['Block A']);
    expect(state.errorMessage, isNull);
  });

  test('addBlock surfaces ApiException message', () async {
    final repo = _FakeRepo([])..throwOnMutate = true;
    final container = containerWith(repo);
    addTearDown(container.dispose);

    await container.read(structureProvider.notifier).addBlock('X');
    final state = container.read(structureProvider);
    expect(state.errorMessage, 'boom');
  });
}
