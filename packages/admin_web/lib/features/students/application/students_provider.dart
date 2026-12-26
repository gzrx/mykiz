import 'package:api_client/api_client.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_core/shared_core.dart';

import '../data/students_repository.dart';

/// State for the admin student list screen.
class StudentsListState {
  const StudentsListState({
    this.students = const [],
    this.meta,
    this.isLoading = false,
    this.errorMessage,
    this.currentPage = 1,
    this.query = '',
    this.residency,
    this.studyLevel,
  });

  final List<StudentSummary> students;
  final PaginationMeta? meta;
  final bool isLoading;
  final String? errorMessage;
  final int currentPage;
  final String query;

  /// `resident` | `not_resident` | null (all).
  final String? residency;

  /// Study-level filter, or null (all).
  final String? studyLevel;

  StudentsListState copyWith({
    List<StudentSummary>? students,
    PaginationMeta? meta,
    bool? isLoading,
    String? errorMessage,
    int? currentPage,
    String? query,
    String? residency,
    bool clearResidency = false,
    String? studyLevel,
    bool clearStudyLevel = false,
  }) {
    return StudentsListState(
      students: students ?? this.students,
      meta: meta ?? this.meta,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage,
      currentPage: currentPage ?? this.currentPage,
      query: query ?? this.query,
      residency: clearResidency ? null : (residency ?? this.residency),
      studyLevel: clearStudyLevel ? null : (studyLevel ?? this.studyLevel),
    );
  }
}

/// Notifier managing the student list state.
class StudentsListNotifier extends StateNotifier<StudentsListState> {
  StudentsListNotifier(this._repository) : super(const StudentsListState());

  final StudentsRepository _repository;

  Future<void> fetch({int page = 1}) async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final response = await _repository.listStudents(
        page: page,
        search: state.query.isEmpty ? null : state.query,
        residency: state.residency,
        studyLevel: state.studyLevel,
      );
      state = state.copyWith(
        students: response.items,
        meta: response.meta,
        currentPage: page,
        isLoading: false,
      );
    } on ApiException catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.message);
    } catch (_) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'An unexpected error occurred.',
      );
    }
  }

  Future<void> setQuery(String query) async {
    state = state.copyWith(query: query);
    await fetch();
  }

  Future<void> setResidency(String? residency) async {
    state = residency == null
        ? state.copyWith(clearResidency: true)
        : state.copyWith(residency: residency);
    await fetch();
  }

  Future<void> setStudyLevel(String? level) async {
    state = level == null
        ? state.copyWith(clearStudyLevel: true)
        : state.copyWith(studyLevel: level);
    await fetch();
  }

  Future<void> nextPage() async {
    final meta = state.meta;
    if (meta != null && state.currentPage < meta.totalPages) {
      await fetch(page: state.currentPage + 1);
    }
  }

  Future<void> previousPage() async {
    if (state.currentPage > 1) {
      await fetch(page: state.currentPage - 1);
    }
  }
}

/// Provider for the student list notifier.
final studentsListProvider =
    StateNotifierProvider<StudentsListNotifier, StudentsListState>((ref) {
  final repository = ref.watch(studentsRepositoryProvider);
  return StudentsListNotifier(repository);
});

/// Full profile for one student, by id.
final studentDetailProvider =
    FutureProvider.family<StudentProfile, String>((ref, id) async {
  final repository = ref.watch(studentsRepositoryProvider);
  return repository.getStudent(id);
});
