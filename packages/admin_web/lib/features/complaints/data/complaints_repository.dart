import 'dart:typed_data';

import 'package:api_client/api_client.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_core/shared_core.dart';

import '../../auth/data/auth_repository.dart';

/// Repository that handles complaints API calls.
class ComplaintsRepository {
  const ComplaintsRepository(this._client);

  final MyKizApiClient _client;

  /// Returns a paginated list of all complaints (admin sees all), optionally
  /// filtered by [status], text [q], [hasImage], and [sort].
  Future<PaginatedResponse<Complaint>> listComplaints({
    int page = 1,
    int limit = 20,
    String? status,
    String? q,
    bool? hasImage,
    String? sort,
  }) {
    return _client.listComplaints(
      page: page,
      limit: limit,
      status: status,
      q: q,
      hasImage: hasImage,
      sort: sort,
    );
  }

  /// Returns a single complaint by [id].
  Future<Complaint> getComplaint(String id) {
    return _client.getComplaint(id);
  }

  /// Changes a complaint's status to [newStatus] (adjacent step, either
  /// direction), optionally recording a [resolutionNote] when resolving.
  Future<Complaint> changeStatus(
    String id, {
    required String newStatus,
    String? resolutionNote,
  }) {
    return _client.changeComplaintStatus(
      id,
      status: newStatus,
      resolutionNote: resolutionNote,
    );
  }

  /// Returns the audit trail for a complaint.
  Future<List<ComplaintEvent>> listEvents(String id) {
    return _client.listComplaintEvents(id);
  }

  /// Retrieves an image by its storage [key] as raw bytes.
  Future<Uint8List> getImage(String key) {
    return _client.getImage(key);
  }
}

/// Provider for the [ComplaintsRepository].
final complaintsRepositoryProvider = Provider<ComplaintsRepository>((ref) {
  final client = ref.watch(apiClientProvider);
  return ComplaintsRepository(client);
});
