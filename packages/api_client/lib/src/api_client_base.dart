import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:shared_core/shared_core.dart';

import 'exceptions.dart';

/// A new image to upload with an announcement.
class AnnouncementImageUpload {
  const AnnouncementImageUpload({required this.bytes, required this.mimeType});
  final Uint8List bytes;
  final String mimeType;
}

/// An ordered image slot for an announcement update: keep an existing stored
/// key, or add a new file.
class AnnouncementImageRef {
  const AnnouncementImageRef.existing(String key)
      : existingKey = key,
        newFile = null;
  const AnnouncementImageRef.newFile(AnnouncementImageUpload file)
      : existingKey = null,
        newFile = file;

  final String? existingKey;
  final AnnouncementImageUpload? newFile;

  bool get isExisting => existingKey != null;
}

/// A new image to upload with a complaint.
class ComplaintImageUpload {
  const ComplaintImageUpload({required this.bytes, required this.mimeType});
  final Uint8List bytes;
  final String mimeType;
}

/// A new profile photo to upload with registration or a profile update.
class ProfilePhotoUpload {
  const ProfilePhotoUpload({required this.bytes, required this.mimeType});
  final Uint8List bytes;
  final String mimeType;
}

/// A place gallery image to upload (raw bytes + MIME type).
class PlaceImageUpload {
  const PlaceImageUpload({required this.bytes, required this.mimeType});
  final Uint8List bytes;
  final String mimeType;
}

/// Login response containing the JWT token and user data.
class LoginResponse {
  const LoginResponse({required this.token, required this.user});

  final String token;
  final User user;
}

/// Paginated list response containing items and pagination metadata.
class PaginatedResponse<T> {
  const PaginatedResponse({required this.items, required this.meta});

  final List<T> items;
  final PaginationMeta meta;
}

/// Response for the student's own applications endpoint.
class MyApplicationsResponse {
  const MyApplicationsResponse({required this.active, required this.history});

  final List<AccommodationApplication> active;
  final List<AccommodationApplication> history;
}

/// Response for minting a check-in/out QR token.
class CheckinTokenResponse {
  const CheckinTokenResponse({required this.token, required this.expiresAt});

  final String token;
  final DateTime expiresAt;
}

/// Typed HTTP client for the MyKIZ Backend API.
///
/// Wraps [Dio] with typed methods for all backend endpoints, automatic
/// response deserialization into shared_core models, and HTTP error mapping
/// to typed [ApiException] subclasses.
class MyKizApiClient {
  /// Creates an API client configured with the given [baseUrl].
  ///
  /// Optionally accepts a pre-configured [Dio] instance for testing.
  ///
  /// [onUnauthorized], if provided, is invoked whenever a request maps to
  /// a 401 [UnauthorizedException], before the exception propagates.
  MyKizApiClient({
    required String baseUrl,
    Dio? dio,
    void Function()? onUnauthorized,
  })  : _dio = dio ??
            Dio(
              BaseOptions(
                baseUrl: baseUrl,
                connectTimeout: const Duration(seconds: 30),
                receiveTimeout: const Duration(seconds: 30),
                sendTimeout: const Duration(seconds: 30),
                contentType: 'application/json',
              ),
            ),
        _onUnauthorized = onUnauthorized;

  final Dio _dio;
  final void Function()? _onUnauthorized;

  /// Sets the Bearer token for authenticated requests.
  void setToken(String token) {
    _dio.options.headers['Authorization'] = 'Bearer $token';
  }

  /// Clears the authentication token.
  void clearToken() {
    _dio.options.headers.remove('Authorization');
  }

  // ---------------------------------------------------------------------------
  // Auth
  // ---------------------------------------------------------------------------

  /// Authenticates a user and returns a [LoginResponse] with JWT and user data.
  ///
  /// POST /api/v1/auth/login
  Future<LoginResponse> login({
    required String identifier,
    required String password,
  }) async {
    final response = await _request<Map<String, dynamic>>(
      () => _dio.post<Map<String, dynamic>>(
        '/api/v1/auth/login',
        data: {'identifier': identifier, 'password': password},
      ),
    );

    final data = response['data'] as Map<String, dynamic>;
    return LoginResponse(
      token: data['token'] as String,
      user: User.fromJson(data['user'] as Map<String, dynamic>),
    );
  }

  /// Registers a new student and returns a [LoginResponse] (instant login).
  ///
  /// POST /api/v1/auth/register (JSON, or multipart when [photo] is provided).
  Future<LoginResponse> register({
    required String identifier,
    required String name,
    required String email,
    required String password,
    ProfilePhotoUpload? photo,
  }) async {
    Object data;
    if (photo == null) {
      data = {
        'identifier': identifier,
        'name': name,
        'email': email,
        'password': password,
      };
    } else {
      final form = FormData.fromMap({
        'identifier': identifier,
        'name': name,
        'email': email,
        'password': password,
      });
      form.files.add(
        MapEntry(
          'photo',
          MultipartFile.fromBytes(
            photo.bytes,
            filename: 'photo',
            contentType: DioMediaType.parse(photo.mimeType),
          ),
        ),
      );
      data = form;
    }

    final response = await _request<Map<String, dynamic>>(
      () => _dio.post<Map<String, dynamic>>('/api/v1/auth/register', data: data),
    );
    final payload = response['data'] as Map<String, dynamic>;
    return LoginResponse(
      token: payload['token'] as String,
      user: User.fromJson(payload['user'] as Map<String, dynamic>),
    );
  }

  /// Changes the authenticated user's password.
  ///
  /// POST /api/v1/auth/change-password. Returns normally on success. A wrong
  /// current password surfaces as [ForbiddenException] (403); a weak/reused
  /// new password as [ValidationException] (400).
  Future<void> changePassword({
    required String oldPassword,
    required String newPassword,
  }) async {
    await _request<Map<String, dynamic>>(
      () => _dio.post<Map<String, dynamic>>(
        '/api/v1/auth/change-password',
        data: {'oldPassword': oldPassword, 'newPassword': newPassword},
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Students & profile
  // ---------------------------------------------------------------------------

  /// Returns the authenticated student's own profile.
  ///
  /// GET /api/v1/students/me
  Future<StudentProfile> getMyProfile() async {
    final response = await _request<Map<String, dynamic>>(
      () => _dio.get<Map<String, dynamic>>('/api/v1/students/me'),
    );
    return StudentProfile.fromJson(response['data'] as Map<String, dynamic>);
  }

  /// Updates the authenticated student's own profile. Only non-null fields are
  /// sent. Uses multipart when [photo] is provided.
  ///
  /// PATCH /api/v1/students/me
  Future<StudentProfile> updateMyProfile({
    String? name,
    String? email,
    String? phone,
    String? nationality,
    String? idDocument,
    String? idDocumentType,
    String? programme,
    String? faculty,
    String? studyLevel,
    int? studyYear,
    int? studySemester,
    ProfilePhotoUpload? photo,
  }) async {
    final fields = <String, dynamic>{
      if (name != null) 'name': name,
      if (email != null) 'email': email,
      if (phone != null) 'phone': phone,
      if (nationality != null) 'nationality': nationality,
      if (idDocument != null) 'idDocument': idDocument,
      if (idDocumentType != null) 'idDocumentType': idDocumentType,
      if (programme != null) 'programme': programme,
      if (faculty != null) 'faculty': faculty,
      if (studyLevel != null) 'studyLevel': studyLevel,
      if (studyYear != null) 'studyYear': studyYear,
      if (studySemester != null) 'studySemester': studySemester,
    };

    Object data;
    if (photo == null) {
      data = fields;
    } else {
      final form = FormData.fromMap(
        fields.map((k, v) => MapEntry(k, '$v')),
      );
      form.files.add(
        MapEntry(
          'photo',
          MultipartFile.fromBytes(
            photo.bytes,
            filename: 'photo',
            contentType: DioMediaType.parse(photo.mimeType),
          ),
        ),
      );
      data = form;
    }

    final response = await _request<Map<String, dynamic>>(
      () => _dio.patch<Map<String, dynamic>>('/api/v1/students/me', data: data),
    );
    return StudentProfile.fromJson(response['data'] as Map<String, dynamic>);
  }

  /// Returns all faculties with nested programmes (for dropdowns).
  ///
  /// GET /api/v1/reference/faculties
  Future<List<Faculty>> listFaculties() async {
    final response = await _request<Map<String, dynamic>>(
      () => _dio.get<Map<String, dynamic>>('/api/v1/reference/faculties'),
    );
    return (response['data'] as List<dynamic>)
        .map((e) => Faculty.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// Admin: paginated, filterable student directory.
  ///
  /// GET /api/v1/admin/students
  Future<PaginatedResponse<StudentSummary>> listStudents({
    String? search,
    String? residency,
    String? studyLevel,
    int page = 1,
    int limit = 20,
  }) async {
    final response = await _request<Map<String, dynamic>>(
      () => _dio.get<Map<String, dynamic>>(
        '/api/v1/admin/students',
        queryParameters: {
          'page': page,
          'limit': limit,
          if (search != null && search.isNotEmpty) 'search': search,
          if (residency != null && residency.isNotEmpty) 'residency': residency,
          if (studyLevel != null && studyLevel.isNotEmpty)
            'studyLevel': studyLevel,
        },
      ),
    );
    final items = (response['data'] as List<dynamic>)
        .map((e) => StudentSummary.fromJson(e as Map<String, dynamic>))
        .toList();
    return PaginatedResponse(items: items, meta: _metaOf(response, items.length));
  }

  /// Admin: full profile for one student.
  ///
  /// GET /api/v1/admin/students/:id
  Future<StudentProfile> getStudent(String id) async {
    final response = await _request<Map<String, dynamic>>(
      () => _dio.get<Map<String, dynamic>>('/api/v1/admin/students/$id'),
    );
    return StudentProfile.fromJson(response['data'] as Map<String, dynamic>);
  }

  // ---------------------------------------------------------------------------
  // Announcements
  // ---------------------------------------------------------------------------

  /// Returns a paginated list of announcements.
  ///
  /// GET /api/v1/announcements
  Future<PaginatedResponse<Announcement>> listAnnouncements({
    int page = 1,
    int limit = 20,
  }) async {
    final response = await _request<Map<String, dynamic>>(
      () => _dio.get<Map<String, dynamic>>(
        '/api/v1/announcements',
        queryParameters: {'page': page, 'limit': limit},
      ),
    );

    final items = (response['data'] as List<dynamic>)
        .map((e) => Announcement.fromJson(e as Map<String, dynamic>))
        .toList();
    final meta = _metaOf(response, items.length);

    return PaginatedResponse(items: items, meta: meta);
  }

  /// Returns a single announcement by [id].
  ///
  /// GET /api/v1/announcements/:id
  Future<Announcement> getAnnouncement(String id) async {
    final response = await _request<Map<String, dynamic>>(
      () => _dio.get<Map<String, dynamic>>('/api/v1/announcements/$id'),
    );

    return Announcement.fromJson(response['data'] as Map<String, dynamic>);
  }

  /// Creates a new announcement. Requires admin role.
  ///
  /// POST /api/v1/announcements
  Future<Announcement> createAnnouncement({
    required String title,
    required String body,
    List<AnnouncementImageUpload> images = const [],
  }) async {
    if (images.isEmpty) {
      final response = await _request<Map<String, dynamic>>(
        () => _dio.post<Map<String, dynamic>>(
          '/api/v1/announcements',
          data: {'title': title, 'body': body},
        ),
      );
      return Announcement.fromJson(response['data'] as Map<String, dynamic>);
    }

    final order = <String>[for (var i = 0; i < images.length; i++) 'new:$i'];
    final form = FormData.fromMap({
      'title': title,
      'body': body,
      'imageOrder': jsonEncode(order),
    });
    for (var i = 0; i < images.length; i++) {
      form.files.add(
        MapEntry(
          'image_$i',
          MultipartFile.fromBytes(
            images[i].bytes,
            filename: 'image_$i',
            contentType: DioMediaType.parse(images[i].mimeType),
          ),
        ),
      );
    }

    final response = await _request<Map<String, dynamic>>(
      () => _dio.post<Map<String, dynamic>>(
        '/api/v1/announcements',
        data: form,
      ),
    );
    return Announcement.fromJson(response['data'] as Map<String, dynamic>);
  }

  /// Updates an existing announcement. Requires admin role.
  ///
  /// PATCH /api/v1/announcements/:id
  Future<Announcement> updateAnnouncement(
    String id, {
    String? title,
    String? body,
    List<AnnouncementImageRef>? images,
  }) async {
    if (images == null) {
      final data = <String, dynamic>{};
      if (title != null) data['title'] = title;
      if (body != null) data['body'] = body;

      final response = await _request<Map<String, dynamic>>(
        () => _dio.patch<Map<String, dynamic>>(
          '/api/v1/announcements/$id',
          data: data,
        ),
      );
      return Announcement.fromJson(response['data'] as Map<String, dynamic>);
    }

    final order = <String>[];
    final fields = <String, dynamic>{};
    if (title != null) fields['title'] = title;
    if (body != null) fields['body'] = body;
    final form = FormData.fromMap(fields);

    var newIndex = 0;
    for (final ref in images) {
      if (ref.isExisting) {
        order.add('existing:${ref.existingKey}');
      } else {
        order.add('new:$newIndex');
        form.files.add(
          MapEntry(
            'image_$newIndex',
            MultipartFile.fromBytes(
              ref.newFile!.bytes,
              filename: 'image_$newIndex',
              contentType: DioMediaType.parse(ref.newFile!.mimeType),
            ),
          ),
        );
        newIndex++;
      }
    }
    form.fields.add(MapEntry('imageOrder', jsonEncode(order)));

    final response = await _request<Map<String, dynamic>>(
      () => _dio.patch<Map<String, dynamic>>(
        '/api/v1/announcements/$id',
        data: form,
      ),
    );
    return Announcement.fromJson(response['data'] as Map<String, dynamic>);
  }

  /// Soft-deletes an announcement. Requires admin role.
  ///
  /// DELETE /api/v1/announcements/:id
  Future<void> deleteAnnouncement(String id) async {
    await _request<Map<String, dynamic>>(
      () => _dio.delete<Map<String, dynamic>>('/api/v1/announcements/$id'),
    );
  }

  // ---------------------------------------------------------------------------
  // Complaints
  // ---------------------------------------------------------------------------

  /// Returns a paginated list of complaints (scoped by role).
  ///
  /// GET /api/v1/complaints
  Future<PaginatedResponse<Complaint>> listComplaints({
    int page = 1,
    int limit = 20,
    String? status,
    String? q,
    bool? hasImage,
    String? sort,
  }) async {
    final response = await _request<Map<String, dynamic>>(
      () => _dio.get<Map<String, dynamic>>(
        '/api/v1/complaints',
        queryParameters: {
          'page': page,
          'limit': limit,
          if (status != null) 'status': status,
          if (q != null && q.isNotEmpty) 'q': q,
          if (hasImage != null) 'hasImage': hasImage,
          if (sort != null) 'sort': sort,
        },
      ),
    );

    final items = (response['data'] as List<dynamic>)
        .map((e) => Complaint.fromJson(e as Map<String, dynamic>))
        .toList();
    final meta = _metaOf(response, items.length);

    return PaginatedResponse(items: items, meta: meta);
  }

  /// Returns a single complaint by [id] (scoped by role).
  ///
  /// GET /api/v1/complaints/:id
  Future<Complaint> getComplaint(String id) async {
    final response = await _request<Map<String, dynamic>>(
      () => _dio.get<Map<String, dynamic>>('/api/v1/complaints/$id'),
    );

    return Complaint.fromJson(response['data'] as Map<String, dynamic>);
  }

  /// Submits a new complaint with 0–5 images. Requires student role.
  ///
  /// POST /api/v1/complaints (multipart/form-data)
  Future<Complaint> submitComplaint({
    required String description,
    required String location,
    String category = 'other',
    List<ComplaintImageUpload> images = const [],
  }) async {
    final formData = FormData.fromMap({
      'description': description,
      'location': location,
      'category': category,
    });
    for (var i = 0; i < images.length; i++) {
      formData.files.add(
        MapEntry(
          'image',
          MultipartFile.fromBytes(
            images[i].bytes,
            filename: 'image_$i',
            contentType: DioMediaType.parse(images[i].mimeType),
          ),
        ),
      );
    }

    final response = await _request<Map<String, dynamic>>(
      () => _dio.post<Map<String, dynamic>>(
        '/api/v1/complaints',
        data: formData,
      ),
    );

    return Complaint.fromJson(response['data'] as Map<String, dynamic>);
  }

  /// Edits a complaint's content. Owner + `submitted` only (server-enforced).
  ///
  /// PATCH /api/v1/complaints/:id (multipart/form-data)
  Future<Complaint> updateComplaint(
    String id, {
    String? description,
    String? location,
    String? category,
    List<ComplaintImageUpload> addImages = const [],
    List<String> removeKeys = const [],
  }) async {
    final fields = <String, dynamic>{};
    if (description != null) fields['description'] = description;
    if (location != null) fields['location'] = location;
    if (category != null) fields['category'] = category;
    final formData = FormData.fromMap(fields);
    for (final key in removeKeys) {
      formData.fields.add(MapEntry('remove', key));
    }
    for (var i = 0; i < addImages.length; i++) {
      formData.files.add(
        MapEntry(
          'image',
          MultipartFile.fromBytes(
            addImages[i].bytes,
            filename: 'image_$i',
            contentType: DioMediaType.parse(addImages[i].mimeType),
          ),
        ),
      );
    }

    final response = await _request<Map<String, dynamic>>(
      () => _dio.patch<Map<String, dynamic>>(
        '/api/v1/complaints/$id',
        data: formData,
      ),
    );

    return Complaint.fromJson(response['data'] as Map<String, dynamic>);
  }

  /// Changes a complaint's status one adjacent step (forward or backward).
  /// Requires admin role. Optionally records a [resolutionNote] when resolving.
  ///
  /// PATCH /api/v1/complaints/:id/status
  Future<Complaint> changeComplaintStatus(
    String id, {
    required String status,
    String? resolutionNote,
  }) async {
    final response = await _request<Map<String, dynamic>>(
      () => _dio.patch<Map<String, dynamic>>(
        '/api/v1/complaints/$id/status',
        data: {
          'status': status,
          if (resolutionNote != null) 'resolutionNote': resolutionNote,
        },
      ),
    );

    return Complaint.fromJson(response['data'] as Map<String, dynamic>);
  }

  /// Returns the audit trail for a complaint (oldest first).
  ///
  /// GET /api/v1/complaints/:id/events
  Future<List<ComplaintEvent>> listComplaintEvents(String id) async {
    final response = await _request<Map<String, dynamic>>(
      () => _dio.get<Map<String, dynamic>>('/api/v1/complaints/$id/events'),
    );
    return (response['data'] as List<dynamic>)
        .map((e) => ComplaintEvent.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  // ---------------------------------------------------------------------------
  // Accommodation
  // ---------------------------------------------------------------------------

  /// Returns the current accommodation settings (application window status).
  ///
  /// GET /api/v1/accommodation/settings
  Future<Map<String, dynamic>> getAccommodationSettings() async {
    final response = await _request<Map<String, dynamic>>(
      () => _dio.get<Map<String, dynamic>>('/api/v1/accommodation/settings'),
    );
    return response['data'] as Map<String, dynamic>;
  }

  /// Updates the accommodation application window setting. Admin only.
  ///
  /// PUT /api/v1/accommodation/settings
  Future<Map<String, dynamic>> updateAccommodationSettings({
    required bool open,
  }) async {
    final response = await _request<Map<String, dynamic>>(
      () => _dio.put<Map<String, dynamic>>(
        '/api/v1/accommodation/settings',
        data: {'open': open},
      ),
    );
    return response['data'] as Map<String, dynamic>;
  }

  /// Returns accommodation blocks. Admins may include inactive.
  ///
  /// GET /api/v1/accommodation/blocks?includeInactive=
  Future<List<Block>> listBlocks({bool includeInactive = false}) async {
    final response = await _request<Map<String, dynamic>>(
      () => _dio.get<Map<String, dynamic>>(
        '/api/v1/accommodation/blocks',
        queryParameters: includeInactive ? {'includeInactive': 'true'} : null,
      ),
    );

    return (response['data'] as List<dynamic>)
        .map((e) => Block.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// Creates a block. POST /api/v1/accommodation/blocks
  Future<Block> createBlock(String name) async {
    final response = await _request<Map<String, dynamic>>(
      () => _dio.post<Map<String, dynamic>>(
        '/api/v1/accommodation/blocks',
        data: {'name': name},
      ),
    );
    return Block.fromJson(response['data'] as Map<String, dynamic>);
  }

  /// Updates a block. PATCH /api/v1/accommodation/blocks/:id
  Future<Block> updateBlock(
    String id, {
    String? name,
    bool? isActive,
  }) async {
    final response = await _request<Map<String, dynamic>>(
      () => _dio.patch<Map<String, dynamic>>(
        '/api/v1/accommodation/blocks/$id',
        data: {
          if (name != null) 'name': name,
          if (isActive != null) 'isActive': isActive,
        },
      ),
    );
    return Block.fromJson(response['data'] as Map<String, dynamic>);
  }

  /// Creates a room (auto beds). POST /api/v1/accommodation/rooms
  Future<Room> createRoom({
    required String blockId,
    required String roomNumber,
    required String roomType,
  }) async {
    final response = await _request<Map<String, dynamic>>(
      () => _dio.post<Map<String, dynamic>>(
        '/api/v1/accommodation/rooms',
        data: {
          'blockId': blockId,
          'roomNumber': roomNumber,
          'roomType': roomType,
        },
      ),
    );
    return Room.fromJson(response['data'] as Map<String, dynamic>);
  }

  /// Updates a room. PATCH /api/v1/accommodation/rooms/:id
  Future<Room> updateRoom(
    String id, {
    String? roomNumber,
    String? roomType,
    bool? isActive,
  }) async {
    final response = await _request<Map<String, dynamic>>(
      () => _dio.patch<Map<String, dynamic>>(
        '/api/v1/accommodation/rooms/$id',
        data: {
          if (roomNumber != null) 'roomNumber': roomNumber,
          if (roomType != null) 'roomType': roomType,
          if (isActive != null) 'isActive': isActive,
        },
      ),
    );
    return Room.fromJson(response['data'] as Map<String, dynamic>);
  }

  /// Returns a paginated, filterable list of accommodation applications.
  ///
  /// GET /api/v1/accommodation/applications?status=&page=&limit=
  Future<Map<String, dynamic>> listApplications({
    String? status,
    int page = 1,
    int limit = 20,
  }) async {
    final queryParams = <String, dynamic>{
      'page': page,
      'limit': limit,
    };
    if (status != null && status.isNotEmpty) queryParams['status'] = status;

    final response = await _request<Map<String, dynamic>>(
      () => _dio.get<Map<String, dynamic>>(
        '/api/v1/accommodation/applications',
        queryParameters: queryParams,
      ),
    );
    return response;
  }

  /// Returns the student's own applications split into active and history.
  ///
  /// GET /api/v1/accommodation/my-applications
  Future<MyApplicationsResponse> getMyApplications() async {
    final response = await _request<Map<String, dynamic>>(
      () => _dio.get<Map<String, dynamic>>(
        '/api/v1/accommodation/my-applications',
      ),
    );

    final data = response['data'] as Map<String, dynamic>;
    final active = (data['active'] as List<dynamic>)
        .map(
            (e) => AccommodationApplication.fromJson(e as Map<String, dynamic>))
        .toList();
    final history = (data['history'] as List<dynamic>)
        .map(
            (e) => AccommodationApplication.fromJson(e as Map<String, dynamic>))
        .toList();

    return MyApplicationsResponse(active: active, history: history);
  }

  /// Submits a new accommodation application for a monthly room.
  ///
  /// Returns the created [AccommodationApplication] along with the id of the
  /// deposit [Fee] that was created alongside it, so the caller can proceed
  /// straight to checkout.
  ///
  /// POST /api/v1/accommodation/applications
  Future<({AccommodationApplication application, String depositFeeId})>
      submitAccommodationApplication({
    required String roomType,
    required DateTime tenancyStart,
    required DateTime tenancyEnd,
  }) async {
    final body = <String, dynamic>{
      'roomType': roomType,
      'tenancyStart': tenancyStart.toIso8601String(),
      'tenancyEnd': tenancyEnd.toIso8601String(),
    };

    final response = await _request<Map<String, dynamic>>(
      () => _dio.post<Map<String, dynamic>>(
        '/api/v1/accommodation/applications',
        data: body,
      ),
    );

    final data = response['data'] as Map<String, dynamic>;
    return (
      application: AccommodationApplication.fromJson(
          data['application'] as Map<String, dynamic>),
      depositFeeId: data['depositFeeId'] as String,
    );
  }

  /// Checks in an application by UUID.
  ///
  /// POST /api/v1/accommodation/check-in
  Future<AccommodationApplication> checkIn({
    required String applicationId,
  }) async {
    final response = await _request<Map<String, dynamic>>(
      () => _dio.post<Map<String, dynamic>>(
        '/api/v1/accommodation/check-in',
        data: {'applicationId': applicationId},
      ),
    );
    return AccommodationApplication.fromJson(
        response['data'] as Map<String, dynamic>);
  }

  /// Checks out an application by UUID.
  ///
  /// POST /api/v1/accommodation/check-out
  Future<AccommodationApplication> checkOut({
    required String applicationId,
  }) async {
    final response = await _request<Map<String, dynamic>>(
      () => _dio.post<Map<String, dynamic>>(
        '/api/v1/accommodation/check-out',
        data: {'applicationId': applicationId},
      ),
    );
    return AccommodationApplication.fromJson(
        response['data'] as Map<String, dynamic>);
  }

  /// Admin: mints a check-in/out QR token for an application.
  ///
  /// POST /api/v1/accommodation/checkin-tokens
  Future<CheckinTokenResponse> createCheckinToken({
    required String applicationId,
    required String action,
  }) async {
    final response = await _request<Map<String, dynamic>>(
      () => _dio.post<Map<String, dynamic>>(
        '/api/v1/accommodation/checkin-tokens',
        data: {'applicationId': applicationId, 'action': action},
      ),
    );
    final data = response['data'] as Map<String, dynamic>;
    return CheckinTokenResponse(
      token: data['token'] as String,
      expiresAt: DateTime.parse(data['expiresAt'] as String),
    );
  }

  /// Admin: returns a token's status: `pending`, `used`, or `expired`.
  ///
  /// GET /api/v1/accommodation/checkin-tokens/:token
  Future<String> getCheckinTokenStatus(String token) async {
    final response = await _request<Map<String, dynamic>>(
      () => _dio.get<Map<String, dynamic>>(
        '/api/v1/accommodation/checkin-tokens/$token',
      ),
    );
    final data = response['data'] as Map<String, dynamic>;
    return data['status'] as String;
  }

  /// Student: redeems a scanned token and returns the updated application.
  ///
  /// POST /api/v1/accommodation/checkin-tokens/:token/redeem
  Future<AccommodationApplication> redeemCheckinToken({
    required String token,
  }) async {
    final response = await _request<Map<String, dynamic>>(
      () => _dio.post<Map<String, dynamic>>(
        '/api/v1/accommodation/checkin-tokens/$token/redeem',
      ),
    );
    return AccommodationApplication.fromJson(
        response['data'] as Map<String, dynamic>);
  }

  /// Rejects an accommodation application with a reason. Admin only.
  ///
  /// POST /api/v1/accommodation/applications/:id/reject
  Future<AccommodationApplication> rejectApplication(
    String id, {
    required String reason,
  }) async {
    final response = await _request<Map<String, dynamic>>(
      () => _dio.post<Map<String, dynamic>>(
        '/api/v1/accommodation/applications/$id/reject',
        data: {'reason': reason},
      ),
    );
    return AccommodationApplication.fromJson(
        response['data'] as Map<String, dynamic>);
  }

  /// Returns a single accommodation application by id. Role-scoped server-side
  /// (admins see any; students only their own).
  ///
  /// GET /api/v1/accommodation/applications/:id
  Future<AccommodationApplication> getApplication(String id) async {
    final response = await _request<Map<String, dynamic>>(
      () => _dio.get<Map<String, dynamic>>(
        '/api/v1/accommodation/applications/$id',
      ),
    );
    return AccommodationApplication.fromJson(
        response['data'] as Map<String, dynamic>);
  }

  /// Returns per-room occupancy counts for a block.
  ///
  /// GET /api/v1/accommodation/occupancy?blockId=...
  Future<List<RoomOccupancy>> getOccupancy(String blockId) async {
    final response = await _request<Map<String, dynamic>>(
      () => _dio.get<Map<String, dynamic>>(
        '/api/v1/accommodation/occupancy',
        queryParameters: {'blockId': blockId},
      ),
    );

    return (response['data'] as List<dynamic>)
        .map((e) => RoomOccupancy.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// Returns rooms filtered by block (and optionally by room type).
  ///
  /// GET /api/v1/accommodation/rooms?blockId=...&roomType=...
  Future<List<Room>> listRooms({
    required String blockId,
    String? roomType,
  }) async {
    final queryParams = <String, dynamic>{'blockId': blockId};
    if (roomType != null) queryParams['roomType'] = roomType;

    final response = await _request<Map<String, dynamic>>(
      () => _dio.get<Map<String, dynamic>>(
        '/api/v1/accommodation/rooms',
        queryParameters: queryParams,
      ),
    );

    return (response['data'] as List<dynamic>)
        .map((e) => Room.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// Returns beds filtered by room.
  ///
  /// GET /api/v1/accommodation/beds?roomId=...
  Future<List<Bed>> listBeds({required String roomId}) async {
    final response = await _request<Map<String, dynamic>>(
      () => _dio.get<Map<String, dynamic>>(
        '/api/v1/accommodation/beds',
        queryParameters: {'roomId': roomId},
      ),
    );

    return (response['data'] as List<dynamic>)
        .map((e) => Bed.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// Returns the authenticated student's fee ledger (deposit + monthly rent).
  ///
  /// GET /api/v1/accommodation/fees
  Future<List<Fee>> getMyFees() async {
    final response = await _request<Map<String, dynamic>>(
      () => _dio.get<Map<String, dynamic>>('/api/v1/accommodation/fees'),
    );

    final data = response['data'] as Map<String, dynamic>;
    return (data['fees'] as List<dynamic>)
        .map((e) => Fee.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// Returns an application's fee ledger (deposit + monthly rent). Admin only.
  ///
  /// GET /api/v1/accommodation/applications/:id/fees
  Future<List<Fee>> getApplicationFees(String applicationId) async {
    final response = await _request<Map<String, dynamic>>(
      () => _dio.get<Map<String, dynamic>>(
        '/api/v1/accommodation/applications/$applicationId/fees',
      ),
    );

    final data = response['data'] as Map<String, dynamic>;
    return (data['fees'] as List<dynamic>)
        .map((e) => Fee.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// Creates a Stripe Checkout session for an unpaid fee and returns the
  /// hosted checkout redirect URL.
  ///
  /// POST /api/v1/accommodation/fees/:id/checkout
  Future<String> createFeeCheckout(String feeId) async {
    final response = await _request<Map<String, dynamic>>(
      () => _dio.post<Map<String, dynamic>>(
        '/api/v1/accommodation/fees/$feeId/checkout',
      ),
    );

    final data = response['data'] as Map<String, dynamic>;
    return data['url'] as String;
  }

  /// Approves an application with a specific bed assignment.
  ///
  /// POST /api/v1/accommodation/applications/:id/approve
  Future<AccommodationApplication> approveApplication(
    String id, {
    required String roomId,
  }) async {
    final response = await _request<Map<String, dynamic>>(
      () => _dio.post<Map<String, dynamic>>(
        '/api/v1/accommodation/applications/$id/approve',
        data: {'roomId': roomId},
      ),
    );

    return AccommodationApplication.fromJson(
        response['data'] as Map<String, dynamic>);
  }

  // ---------------------------------------------------------------------------
  // Bookings
  // ---------------------------------------------------------------------------

  /// Returns a list of active facilities.
  ///
  /// GET /api/v1/facilities
  Future<List<Facility>> listFacilities() async {
    final response = await _request<Map<String, dynamic>>(
      () => _dio.get<Map<String, dynamic>>('/api/v1/facilities'),
    );
    return (response['data'] as List<dynamic>)
        .map((e) => Facility.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// Returns slot configs for a facility.
  ///
  /// GET /api/v1/facilities/:id/slots
  Future<List<FacilitySlotConfig>> getFacilitySlots(String facilityId) async {
    final response = await _request<Map<String, dynamic>>(
      () => _dio.get<Map<String, dynamic>>(
        '/api/v1/facilities/$facilityId/slots',
      ),
    );
    return (response['data'] as List<dynamic>)
        .map((e) => FacilitySlotConfig.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// Returns slot availability for a facility on a specific date.
  ///
  /// GET /api/v1/facilities/:id/availability?date=YYYY-MM-DD
  Future<List<Map<String, dynamic>>> getSlotAvailability(
    String facilityId, {
    required String date,
  }) async {
    final response = await _request<Map<String, dynamic>>(
      () => _dio.get<Map<String, dynamic>>(
        '/api/v1/facilities/$facilityId/availability',
        queryParameters: {'date': date},
      ),
    );
    return (response['data'] as List<dynamic>)
        .map((e) => e as Map<String, dynamic>)
        .toList();
  }

  /// Returns a paginated list of the student's bookings.
  ///
  /// GET /api/v1/bookings?type=active|history&page=&limit=
  Future<PaginatedResponse<Booking>> listBookings({
    String type = 'active',
    int page = 1,
    int limit = 20,
  }) async {
    final response = await _request<Map<String, dynamic>>(
      () => _dio.get<Map<String, dynamic>>(
        '/api/v1/bookings',
        queryParameters: {'type': type, 'page': page, 'limit': limit},
      ),
    );
    final items = (response['data'] as List<dynamic>)
        .map((e) => Booking.fromJson(e as Map<String, dynamic>))
        .toList();
    final meta = _metaOf(response, items.length);
    return PaginatedResponse(items: items, meta: meta);
  }

  /// Submits a new booking.
  ///
  /// POST /api/v1/bookings
  Future<Booking> submitBooking({
    required String facilityId,
    required String slotConfigId,
    required String date,
  }) async {
    final response = await _request<Map<String, dynamic>>(
      () => _dio.post<Map<String, dynamic>>(
        '/api/v1/bookings',
        data: {
          'facilityId': facilityId,
          'slotConfigId': slotConfigId,
          'date': date,
        },
      ),
    );
    return Booking.fromJson(response['data'] as Map<String, dynamic>);
  }

  /// Cancels a booking.
  ///
  /// DELETE /api/v1/bookings/:id
  Future<void> cancelBooking(String id) async {
    await _request<Map<String, dynamic>>(
      () => _dio.delete<Map<String, dynamic>>('/api/v1/bookings/$id'),
    );
  }

  /// QR check-in for a booking.
  ///
  /// POST /api/v1/bookings/check-in
  Future<Booking> checkInBooking({
    required String facilityId,
    required String slotConfigId,
    required String date,
  }) async {
    final response = await _request<Map<String, dynamic>>(
      () => _dio.post<Map<String, dynamic>>(
        '/api/v1/bookings/check-in',
        data: {
          'facilityId': facilityId,
          'slotConfigId': slotConfigId,
          'date': date,
        },
      ),
    );
    return Booking.fromJson(response['data'] as Map<String, dynamic>);
  }

  // ---------------------------------------------------------------------------
  // Bookings (Admin)
  // ---------------------------------------------------------------------------

  /// Returns all bookings (admin), filterable.
  ///
  /// GET /api/v1/admin/bookings
  Future<PaginatedResponse<Booking>> listAllBookings({
    String? facility,
    String? status,
    String? from,
    String? to,
    int page = 1,
    int limit = 20,
  }) async {
    final queryParams = <String, dynamic>{'page': page, 'limit': limit};
    if (facility != null) queryParams['facility'] = facility;
    if (status != null) queryParams['status'] = status;
    if (from != null) queryParams['from'] = from;
    if (to != null) queryParams['to'] = to;

    final response = await _request<Map<String, dynamic>>(
      () => _dio.get<Map<String, dynamic>>(
        '/api/v1/admin/bookings',
        queryParameters: queryParams,
      ),
    );
    final items = (response['data'] as List<dynamic>)
        .map((e) => Booking.fromJson(e as Map<String, dynamic>))
        .toList();
    final meta = _metaOf(response, items.length);
    return PaginatedResponse(items: items, meta: meta);
  }

  /// Approves a pending booking.
  ///
  /// PUT /api/v1/admin/bookings/:id/approve
  Future<Booking> approveBooking(String id) async {
    final response = await _request<Map<String, dynamic>>(
      () => _dio.put<Map<String, dynamic>>(
        '/api/v1/admin/bookings/$id/approve',
      ),
    );
    return Booking.fromJson(response['data'] as Map<String, dynamic>);
  }

  /// Rejects a pending booking with a reason.
  ///
  /// PUT /api/v1/admin/bookings/:id/reject
  Future<Booking> rejectBooking(String id, {required String reason}) async {
    final response = await _request<Map<String, dynamic>>(
      () => _dio.put<Map<String, dynamic>>(
        '/api/v1/admin/bookings/$id/reject',
        data: {'reason': reason},
      ),
    );
    return Booking.fromJson(response['data'] as Map<String, dynamic>);
  }

  /// Creates a booking on behalf of a student (admin).
  ///
  /// POST /api/v1/admin/bookings
  Future<Booking> createManualBooking({
    required String facilityId,
    required String slotConfigId,
    required String date,
    required String studentId,
  }) async {
    final response = await _request<Map<String, dynamic>>(
      () => _dio.post<Map<String, dynamic>>(
        '/api/v1/admin/bookings',
        data: {
          'facilityId': facilityId,
          'slotConfigId': slotConfigId,
          'date': date,
          'studentId': studentId,
        },
      ),
    );
    return Booking.fromJson(response['data'] as Map<String, dynamic>);
  }

  /// Admin: mints a check-in QR token for a confirmed booking.
  ///
  /// POST /api/v1/admin/bookings/checkin-tokens
  Future<CheckinTokenResponse> createBookingCheckinToken({
    required String bookingId,
  }) async {
    final response = await _request<Map<String, dynamic>>(
      () => _dio.post<Map<String, dynamic>>(
        '/api/v1/admin/bookings/checkin-tokens',
        data: {'bookingId': bookingId},
      ),
    );
    final data = response['data'] as Map<String, dynamic>;
    return CheckinTokenResponse(
      token: data['token'] as String,
      expiresAt: DateTime.parse(data['expiresAt'] as String),
    );
  }

  /// Admin: returns a booking token's status: `pending`, `used`, `expired`.
  ///
  /// GET /api/v1/bookings/checkin-tokens/:token
  Future<String> getBookingCheckinTokenStatus(String token) async {
    final response = await _request<Map<String, dynamic>>(
      () => _dio.get<Map<String, dynamic>>(
        '/api/v1/bookings/checkin-tokens/$token',
      ),
    );
    final data = response['data'] as Map<String, dynamic>;
    return data['status'] as String;
  }

  /// Student: redeems a scanned booking token; returns the updated booking.
  ///
  /// POST /api/v1/bookings/checkin-tokens/:token/redeem
  Future<Booking> redeemBookingCheckinToken({required String token}) async {
    final response = await _request<Map<String, dynamic>>(
      () => _dio.post<Map<String, dynamic>>(
        '/api/v1/bookings/checkin-tokens/$token/redeem',
      ),
    );
    return Booking.fromJson(response['data'] as Map<String, dynamic>);
  }

  /// Creates a facility. Admin only.
  ///
  /// POST /api/v1/facilities
  Future<Facility> createFacility({
    required String name,
    required int capacity,
    String? description,
    String approvalMode = 'manual',
  }) async {
    final response = await _request<Map<String, dynamic>>(
      () => _dio.post<Map<String, dynamic>>(
        '/api/v1/facilities',
        data: {
          'name': name,
          'capacity': capacity,
          if (description != null) 'description': description,
          'approvalMode': approvalMode,
        },
      ),
    );
    return Facility.fromJson(response['data'] as Map<String, dynamic>);
  }

  /// Updates facility settings.
  ///
  /// PUT /api/v1/facilities/:id
  Future<Facility> updateFacility(
    String id, {
    bool? isActive,
    String? approvalMode,
    int? graceBeforeMinutes,
    int? graceAfterMinutes,
    String? name,
    String? description,
    int? capacity,
  }) async {
    final data = <String, dynamic>{};
    if (isActive != null) data['isActive'] = isActive;
    if (approvalMode != null) data['approvalMode'] = approvalMode;
    if (graceBeforeMinutes != null) {
      data['graceBeforeMinutes'] = graceBeforeMinutes;
    }
    if (graceAfterMinutes != null) {
      data['graceAfterMinutes'] = graceAfterMinutes;
    }
    if (name != null) data['name'] = name;
    if (description != null) data['description'] = description;
    if (capacity != null) data['capacity'] = capacity;

    final response = await _request<Map<String, dynamic>>(
      () => _dio.put<Map<String, dynamic>>(
        '/api/v1/facilities/$id',
        data: data,
      ),
    );
    return Facility.fromJson(response['data'] as Map<String, dynamic>);
  }

  /// Adds a slot config to a facility.
  ///
  /// POST /api/v1/facilities/:id/slots
  Future<FacilitySlotConfig> addSlotConfig(
    String facilityId, {
    required String startTime,
    required String endTime,
  }) async {
    final response = await _request<Map<String, dynamic>>(
      () => _dio.post<Map<String, dynamic>>(
        '/api/v1/facilities/$facilityId/slots',
        data: {'startTime': startTime, 'endTime': endTime},
      ),
    );
    return FacilitySlotConfig.fromJson(
        response['data'] as Map<String, dynamic>);
  }

  /// Deactivates/deletes a slot config.
  ///
  /// DELETE /api/v1/facilities/:id/slots/:slotId
  Future<void> deleteSlotConfig(String facilityId, String slotId) async {
    await _request<Map<String, dynamic>>(
      () => _dio.delete<Map<String, dynamic>>(
        '/api/v1/facilities/$facilityId/slots/$slotId',
      ),
    );
  }

  /// Blocks a date-slot combination.
  ///
  /// POST /api/v1/facilities/:id/slots/:slotId/block
  Future<BlockedSlot> blockSlot(
    String facilityId,
    String slotId, {
    required String date,
    String? reason,
  }) async {
    final data = <String, dynamic>{'date': date};
    if (reason != null) data['reason'] = reason;

    final response = await _request<Map<String, dynamic>>(
      () => _dio.post<Map<String, dynamic>>(
        '/api/v1/facilities/$facilityId/slots/$slotId/block',
        data: data,
      ),
    );
    return BlockedSlot.fromJson(response['data'] as Map<String, dynamic>);
  }

  /// Unblocks a blocked slot.
  ///
  /// DELETE /api/v1/facilities/:id/blocked-slots/:blockId
  Future<void> unblockSlot(String facilityId, String blockId) async {
    await _request<Map<String, dynamic>>(
      () => _dio.delete<Map<String, dynamic>>(
        '/api/v1/facilities/$facilityId/blocked-slots/$blockId',
      ),
    );
  }

  /// Returns booking summary for a date range.
  ///
  /// GET /api/v1/admin/bookings/summary
  Future<Map<String, dynamic>> getBookingSummary({
    required String from,
    required String to,
  }) async {
    final response = await _request<Map<String, dynamic>>(
      () => _dio.get<Map<String, dynamic>>(
        '/api/v1/admin/bookings/summary',
        queryParameters: {'fromDate': from, 'toDate': to},
      ),
    );
    return response['data'] as Map<String, dynamic>;
  }

  /// Returns daily utilization data.
  ///
  /// GET /api/v1/admin/bookings/utilization
  Future<List<Map<String, dynamic>>> getDailyUtilization({
    required String date,
  }) async {
    final response = await _request<Map<String, dynamic>>(
      () => _dio.get<Map<String, dynamic>>(
        '/api/v1/admin/bookings/utilization',
        queryParameters: {'date': date},
      ),
    );
    return (response['data'] as List<dynamic>)
        .map((e) => e as Map<String, dynamic>)
        .toList();
  }

  /// Returns per-facility booking analytics for a date range.
  ///
  /// GET /api/v1/admin/bookings/facility-analytics
  Future<List<Map<String, dynamic>>> getFacilityAnalytics({
    required String from,
    required String to,
  }) async {
    final response = await _request<Map<String, dynamic>>(
      () => _dio.get<Map<String, dynamic>>(
        '/api/v1/admin/bookings/facility-analytics',
        queryParameters: {'fromDate': from, 'toDate': to},
      ),
    );
    return (response['data'] as List<dynamic>)
        .map((e) => e as Map<String, dynamic>)
        .toList();
  }

  /// Returns daily booking counts for a date range.
  ///
  /// GET /api/v1/admin/bookings/trend
  Future<List<Map<String, dynamic>>> getBookingTrend({
    required String from,
    required String to,
  }) async {
    final response = await _request<Map<String, dynamic>>(
      () => _dio.get<Map<String, dynamic>>(
        '/api/v1/admin/bookings/trend',
        queryParameters: {'fromDate': from, 'toDate': to},
      ),
    );
    return (response['data'] as List<dynamic>)
        .map((e) => e as Map<String, dynamic>)
        .toList();
  }

  /// Returns the export URL for bookings CSV.
  ///
  /// GET /api/v1/admin/bookings/export
  Future<Uint8List> exportBookingsCsv({
    String? facility,
    String? status,
    String? from,
    String? to,
  }) async {
    final queryParams = <String, dynamic>{};
    if (facility != null) queryParams['facility'] = facility;
    if (status != null) queryParams['status'] = status;
    if (from != null) queryParams['from'] = from;
    if (to != null) queryParams['to'] = to;

    try {
      final response = await _dio.get<List<int>>(
        '/api/v1/admin/bookings/export',
        queryParameters: queryParams,
        options: Options(responseType: ResponseType.bytes),
      );
      return Uint8List.fromList(response.data!);
    } on DioException catch (e) {
      throw _mapDioException(e);
    }
  }

  // ---------------------------------------------------------------------------
  // Images
  // ---------------------------------------------------------------------------

  /// Retrieves an image by its storage key as raw bytes.
  ///
  /// GET /api/v1/images/:key
  Future<Uint8List> getImage(String key) async {
    try {
      final response = await _dio.get<List<int>>(
        '/api/v1/images/$key',
        options: Options(responseType: ResponseType.bytes),
      );
      return Uint8List.fromList(response.data!);
    } on DioException catch (e) {
      throw _mapDioException(e);
    }
  }

  // ---------------------------------------------------------------------------
  // Directory
  // ---------------------------------------------------------------------------

  /// Lists directory places. GET /api/v1/places
  Future<List<Place>> listPlaces({
    PlaceCategory? category,
    bool includeInactive = false,
  }) async {
    final response = await _request<Map<String, dynamic>>(
      () => _dio.get<Map<String, dynamic>>(
        '/api/v1/places',
        queryParameters: {
          if (category != null) 'category': category.wire,
          if (includeInactive) 'include_inactive': 'true',
        },
      ),
    );
    return (response['data'] as List<dynamic>)
        .map((e) => Place.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// Fetches one place with its images. GET /api/v1/places/:id
  Future<Place> getPlace(String id) async {
    final response = await _request<Map<String, dynamic>>(
      () => _dio.get<Map<String, dynamic>>('/api/v1/places/$id'),
    );
    return Place.fromJson(response['data'] as Map<String, dynamic>);
  }

  /// Creates a place (admin). POST /api/v1/places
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
  }) async {
    final response = await _request<Map<String, dynamic>>(
      () => _dio.post<Map<String, dynamic>>(
        '/api/v1/places',
        data: {
          'name': name,
          'category': category.wire,
          'shortDescription': shortDescription,
          'fullDescription': fullDescription,
          'amenities': amenities,
          if (openingHours != null) 'openingHours': openingHours,
          if (contactPhone != null) 'contactPhone': contactPhone,
          if (contactWebsite != null) 'contactWebsite': contactWebsite,
          'latitude': latitude,
          'longitude': longitude,
        },
      ),
    );
    return Place.fromJson(response['data'] as Map<String, dynamic>);
  }

  /// Updates a place (admin). PATCH /api/v1/places/:id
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
    int? position,
  }) async {
    final data = <String, dynamic>{};
    if (name != null) data['name'] = name;
    if (category != null) data['category'] = category.wire;
    if (shortDescription != null) data['shortDescription'] = shortDescription;
    if (fullDescription != null) data['fullDescription'] = fullDescription;
    if (amenities != null) data['amenities'] = amenities;
    if (openingHours != null) data['openingHours'] = openingHours;
    if (contactPhone != null) data['contactPhone'] = contactPhone;
    if (contactWebsite != null) data['contactWebsite'] = contactWebsite;
    if (latitude != null) data['latitude'] = latitude;
    if (longitude != null) data['longitude'] = longitude;
    if (position != null) data['position'] = position;

    final response = await _request<Map<String, dynamic>>(
      () => _dio.patch<Map<String, dynamic>>(
        '/api/v1/places/$id',
        data: data,
      ),
    );
    return Place.fromJson(response['data'] as Map<String, dynamic>);
  }

  /// Soft-removes a place (admin). DELETE /api/v1/places/:id
  Future<void> softRemovePlace(String id) async {
    await _request<Map<String, dynamic>>(
      () => _dio.delete<Map<String, dynamic>>('/api/v1/places/$id'),
    );
  }

  /// Restores a soft-removed place (admin). POST /api/v1/places/:id/restore
  Future<void> restorePlace(String id) async {
    await _request<Map<String, dynamic>>(
      () => _dio.post<Map<String, dynamic>>('/api/v1/places/$id/restore'),
    );
  }

  /// Uploads a place gallery image (admin). POST /api/v1/places/:id/images
  Future<PlaceImageRef> addPlaceImage(
    String id,
    PlaceImageUpload upload, {
    bool asCover = false,
  }) async {
    final form = FormData.fromMap({'asCover': asCover ? 'true' : 'false'});
    form.files.add(
      MapEntry(
        'image',
        MultipartFile.fromBytes(
          upload.bytes,
          filename: 'image',
          contentType: DioMediaType.parse(upload.mimeType),
        ),
      ),
    );
    final response = await _request<Map<String, dynamic>>(
      () => _dio.post<Map<String, dynamic>>(
        '/api/v1/places/$id/images',
        data: form,
      ),
    );
    return PlaceImageRef.fromJson(response['data'] as Map<String, dynamic>);
  }

  /// Removes a place image (admin). DELETE /api/v1/places/:id/images/:imageId
  Future<void> removePlaceImage(String id, String imageId) async {
    await _request<Map<String, dynamic>>(
      () => _dio.delete<Map<String, dynamic>>(
        '/api/v1/places/$id/images/$imageId',
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Internal helpers
  // ---------------------------------------------------------------------------

  /// Builds a [PaginationMeta] from a response, synthesizing a sensible
  /// default when the server omits or nulls the `meta` field.
  PaginationMeta _metaOf(Map<String, dynamic> response, int itemCount) {
    final meta = response['meta'];
    if (meta is Map<String, dynamic>) {
      return PaginationMeta.fromJson(meta);
    }
    return PaginationMeta(
      currentPage: 1,
      limit: itemCount == 0 ? 20 : itemCount,
      totalItems: itemCount,
      totalPages: 1,
    );
  }

  /// Executes a request and extracts the response data, mapping errors to
  /// typed exceptions.
  Future<T> _request<T>(Future<Response<T>> Function() request) async {
    try {
      final response = await request();
      return response.data as T;
    } on DioException catch (e) {
      throw _mapDioException(e);
    }
  }

  /// Maps a [DioException] to the appropriate [ApiException] subclass.
  ApiException _mapDioException(DioException e) {
    // Handle timeout errors
    if (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.receiveTimeout ||
        e.type == DioExceptionType.sendTimeout) {
      return const ApiTimeoutException();
    }

    // Handle HTTP error responses
    final response = e.response;
    if (response != null) {
      final data = response.data;
      String code = 'UNKNOWN';
      String message = 'An unexpected error occurred';

      if (data is Map<String, dynamic> && data.containsKey('error')) {
        final error = data['error'] as Map<String, dynamic>;
        code = error['code'] as String? ?? code;
        message = error['message'] as String? ?? message;
      }

      return switch (response.statusCode) {
        401 => () {
            _onUnauthorized?.call();
            return UnauthorizedException(code: code, message: message);
          }(),
        403 => ForbiddenException(code: code, message: message),
        404 => NotFoundException(code: code, message: message),
        400 => ValidationException(code: code, message: message),
        409 => ConflictException(code: code, message: message),
        500 => ServerException(code: code, message: message),
        _ => ServerException(code: code, message: message),
      };
    }

    // Handle connection errors and other failures
    return ServerException(
      code: 'CONNECTION_ERROR',
      message: e.message ?? 'Failed to connect to server',
    );
  }
}
