import 'dart:typed_data';

import 'package:api_client/api_client.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_core/shared_core.dart';

import '../data/complaints_repository.dart';

/// State for the complaints list screen.
class ComplaintsListState {
  const ComplaintsListState({
    this.complaints = const [],
    this.meta,
    this.isLoading = false,
    this.errorMessage,
    this.currentPage = 1,
    this.statusFilter,
    this.query = '',
    this.hasImageOnly = false,
    this.sort = 'newest',
  });

  final List<Complaint> complaints;
  final PaginationMeta? meta;
  final bool isLoading;
  final String? errorMessage;
  final int currentPage;

  /// Active status filter (`submitted`/`in_progress`/`resolved`), or null=all.
  final String? statusFilter;
  final String query;
  final bool hasImageOnly;
  final String sort;

  ComplaintsListState copyWith({
    List<Complaint>? complaints,
    PaginationMeta? meta,
    bool? isLoading,
    String? errorMessage,
    int? currentPage,
    String? statusFilter,
    bool clearStatusFilter = false,
    String? query,
    bool? hasImageOnly,
    String? sort,
  }) {
    return ComplaintsListState(
      complaints: complaints ?? this.complaints,
      meta: meta ?? this.meta,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage,
      currentPage: currentPage ?? this.currentPage,
      statusFilter:
          clearStatusFilter ? null : (statusFilter ?? this.statusFilter),
      query: query ?? this.query,
      hasImageOnly: hasImageOnly ?? this.hasImageOnly,
      sort: sort ?? this.sort,
    );
  }
}

/// Notifier that manages the complaints list state.
class ComplaintsListNotifier extends StateNotifier<ComplaintsListState> {
  ComplaintsListNotifier(this._repository) : super(const ComplaintsListState());

  final ComplaintsRepository _repository;

  /// Fetches complaints for the given [page] using the current filters.
  Future<void> fetchComplaints({int page = 1}) async {
    state = state.copyWith(isLoading: true, errorMessage: null);

    try {
      final response = await _repository.listComplaints(
        page: page,
        status: state.statusFilter,
        q: state.query.isEmpty ? null : state.query,
        hasImage: state.hasImageOnly ? true : null,
        sort: state.sort,
      );
      state = state.copyWith(
        complaints: response.items,
        meta: response.meta,
        currentPage: page,
        isLoading: false,
      );
    } on ApiException catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.message);
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'An unexpected error occurred.',
      );
    }
  }

  /// Sets the status filter (null = all) and reloads from page 1.
  Future<void> setStatusFilter(String? status) async {
    state = status == null
        ? state.copyWith(clearStatusFilter: true)
        : state.copyWith(statusFilter: status);
    await fetchComplaints();
  }

  /// Sets the text query and reloads from page 1.
  Future<void> setQuery(String query) async {
    state = state.copyWith(query: query);
    await fetchComplaints();
  }

  /// Toggles the has-image-only filter and reloads from page 1.
  Future<void> setHasImageOnly(bool value) async {
    state = state.copyWith(hasImageOnly: value);
    await fetchComplaints();
  }

  /// Sets the sort order and reloads from page 1.
  Future<void> setSort(String sort) async {
    state = state.copyWith(sort: sort);
    await fetchComplaints();
  }

  /// Navigates to the next page if available.
  Future<void> nextPage() async {
    final meta = state.meta;
    if (meta != null && state.currentPage < meta.totalPages) {
      await fetchComplaints(page: state.currentPage + 1);
    }
  }

  /// Navigates to the previous page if available.
  Future<void> previousPage() async {
    if (state.currentPage > 1) {
      await fetchComplaints(page: state.currentPage - 1);
    }
  }
}

/// Provider for the complaints list notifier.
final complaintsListProvider =
    StateNotifierProvider<ComplaintsListNotifier, ComplaintsListState>((ref) {
  final repository = ref.watch(complaintsRepositoryProvider);
  return ComplaintsListNotifier(repository);
});

/// State for the complaint detail screen.
class ComplaintDetailState {
  const ComplaintDetailState({
    this.complaint,
    this.isLoading = false,
    this.isAdvancing = false,
    this.errorMessage,
  });

  final Complaint? complaint;
  final bool isLoading;
  final bool isAdvancing;
  final String? errorMessage;

  ComplaintDetailState copyWith({
    Complaint? complaint,
    bool? isLoading,
    bool? isAdvancing,
    String? errorMessage,
  }) {
    return ComplaintDetailState(
      complaint: complaint ?? this.complaint,
      isLoading: isLoading ?? this.isLoading,
      isAdvancing: isAdvancing ?? this.isAdvancing,
      errorMessage: errorMessage,
    );
  }
}

/// Notifier that manages a single complaint's detail state.
class ComplaintDetailNotifier extends StateNotifier<ComplaintDetailState> {
  ComplaintDetailNotifier(this._repository)
      : super(const ComplaintDetailState());

  final ComplaintsRepository _repository;

  /// Fetches a single complaint by [id].
  Future<void> fetchComplaint(String id) async {
    state = state.copyWith(isLoading: true, errorMessage: null);

    try {
      final complaint = await _repository.getComplaint(id);
      state = ComplaintDetailState(complaint: complaint);
    } on ApiException catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.message);
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'An unexpected error occurred.',
      );
    }
  }

  /// Changes the complaint status to [newStatus] (adjacent step either way),
  /// optionally recording a [resolutionNote] when resolving.
  Future<void> changeStatus(String newStatus, {String? resolutionNote}) async {
    final complaint = state.complaint;
    if (complaint == null) return;

    state = state.copyWith(isAdvancing: true, errorMessage: null);

    try {
      final updated = await _repository.changeStatus(
        complaint.id,
        newStatus: newStatus,
        resolutionNote: resolutionNote,
      );
      state = ComplaintDetailState(complaint: updated);
    } on ApiException catch (e) {
      state = state.copyWith(isAdvancing: false, errorMessage: e.message);
    } catch (e) {
      state = state.copyWith(
        isAdvancing: false,
        errorMessage: 'Failed to change status.',
      );
    }
  }
}

/// Provides the audit trail for a complaint by id.
final complaintEventsProvider =
    FutureProvider.family<List<ComplaintEvent>, String>((ref, id) async {
  final repository = ref.watch(complaintsRepositoryProvider);
  return repository.listEvents(id);
});

/// Provider for the complaint detail notifier.
final complaintDetailProvider =
    StateNotifierProvider<ComplaintDetailNotifier, ComplaintDetailState>((ref) {
  final repository = ref.watch(complaintsRepositoryProvider);
  return ComplaintDetailNotifier(repository);
});

/// Provider that fetches a complaint image by its storage key.
///
/// Returns the image bytes or null if the image cannot be loaded.
final complaintImageProvider =
    FutureProvider.family<Uint8List?, String>((ref, imageKey) async {
  final repository = ref.watch(complaintsRepositoryProvider);
  try {
    return await repository.getImage(imageKey);
  } catch (_) {
    return null;
  }
});
