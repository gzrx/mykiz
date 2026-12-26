import 'package:api_client/api_client.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_core/shared_core.dart';

import '../data/accommodation_repository.dart';

/// State for the admin structure (blocks/rooms) management view.
class StructureState {
  const StructureState({
    this.isLoading = false,
    this.errorMessage,
    this.blocks = const [],
  });

  final bool isLoading;
  final String? errorMessage;
  final List<Block> blocks;

  StructureState copyWith({
    bool? isLoading,
    String? errorMessage,
    List<Block>? blocks,
  }) =>
      StructureState(
        isLoading: isLoading ?? this.isLoading,
        errorMessage: errorMessage,
        blocks: blocks ?? this.blocks,
      );
}

class StructureNotifier extends StateNotifier<StructureState> {
  StructureNotifier(this._repo) : super(const StructureState());

  final AccommodationRepository _repo;

  Future<void> fetch() async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final blocks = await _repo.listStructure();
      state = state.copyWith(isLoading: false, blocks: blocks);
    } on ApiException catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.message);
    } catch (_) {
      state = state.copyWith(
          isLoading: false, errorMessage: 'Failed to load structure.');
    }
  }

  Future<void> _mutate(Future<void> Function() op) async {
    state = state.copyWith(errorMessage: null);
    try {
      await op();
      await fetch();
    } on ApiException catch (e) {
      state = state.copyWith(errorMessage: e.message);
    } catch (_) {
      state = state.copyWith(errorMessage: 'Operation failed.');
    }
  }

  Future<void> addBlock(String name) => _mutate(() => _repo.createBlock(name));

  Future<void> editBlock(String id, {String? name, bool? isActive}) =>
      _mutate(() => _repo.updateBlock(id, name: name, isActive: isActive));

  Future<void> addRoom({
    required String blockId,
    required String roomNumber,
    required String roomType,
  }) =>
      _mutate(() => _repo.createRoom(
            blockId: blockId,
            roomNumber: roomNumber,
            roomType: roomType,
          ));

  Future<void> editRoom(
    String id, {
    String? roomNumber,
    String? roomType,
    bool? isActive,
  }) =>
      _mutate(() => _repo.updateRoom(
            id,
            roomNumber: roomNumber,
            roomType: roomType,
            isActive: isActive,
          ));
}

final structureProvider =
    StateNotifierProvider<StructureNotifier, StructureState>((ref) {
  final repo = ref.watch(accommodationRepositoryProvider);
  return StructureNotifier(repo);
});
