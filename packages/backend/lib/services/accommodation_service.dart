import 'dart:convert';
import 'dart:math';

import 'package:postgres/postgres.dart';
import 'package:shared_core/shared_core.dart';
import 'package:uuid/uuid.dart';

import 'accommodation_exception.dart';
import 'accommodation_structure_logic.dart';
import 'database.dart';
import 'fee_accrual_logic.dart';

/// Pure predicate mirroring the redeem gating in
/// [AccommodationService.redeemCheckinToken]: a token is redeemable if and
/// only if it is still `pending` and `now` has not passed `expiresAt`
/// (expiry boundary is inclusive — a token is valid up to and including its
/// `expiresAt` instant).
bool isCheckinTokenRedeemable({
  required String status,
  required DateTime now,
  required DateTime expiresAt,
}) {
  return status == 'pending' && !now.isAfter(expiresAt);
}

/// Service responsible for accommodation management operations.
class AccommodationService {
  AccommodationService();

  static final _uuid = Uuid();

  // ---------------------------------------------------------------------------
  // Settings
  // ---------------------------------------------------------------------------

  /// Returns the current accommodation settings as a Map.
  /// Keys: 'applications_open' (bool), 'window_id' (String?).
  Future<Map<String, dynamic>> getSettings() async {
    final result = await Database.query(
      'SELECT key, value FROM accommodation_settings '
      "WHERE key IN ('applications_open', 'window_id')",
    );

    final settings = <String, dynamic>{};
    for (final row in result) {
      final key = row[0] as String;
      final value = row[1] as String;
      if (key == 'applications_open') {
        settings['applications_open'] = value == 'true';
      } else {
        settings[key] = value;
      }
    }

    // Defaults if not present
    settings.putIfAbsent('applications_open', () => false);
    return settings;
  }

  /// Updates the application window toggle.
  /// When opening (open=true), generates and stores a new window_id.
  Future<Map<String, dynamic>> updateSettings({required bool open}) async {
    final now = DateTime.now().toUtc();

    await Database.query(
      'INSERT INTO accommodation_settings (key, value, updated_at) '
      "VALUES ('applications_open', @value, @now) "
      'ON CONFLICT (key) DO UPDATE SET value = @value, updated_at = @now',
      parameters: {
        'value': open.toString(),
        'now': now,
      },
    );

    // When opening, generate a new window_id
    if (open) {
      final windowId = _uuid.v4();
      await Database.query(
        'INSERT INTO accommodation_settings (key, value, updated_at) '
        "VALUES ('window_id', @windowId, @now) "
        'ON CONFLICT (key) DO UPDATE SET value = @windowId, updated_at = @now',
        parameters: {
          'windowId': windowId,
          'now': now,
        },
      );
    }

    return getSettings();
  }

  // ---------------------------------------------------------------------------
  // Structure: Blocks, Rooms, Occupancy
  // ---------------------------------------------------------------------------

  /// Returns all blocks with their rooms and beds nested.
  Future<List<Block>> listBlocks({bool includeInactive = false}) async {
    final blockWhere = includeInactive ? '' : 'WHERE is_active = TRUE';
    final blockRows = await Database.query(
      'SELECT id, name, is_active FROM blocks $blockWhere ORDER BY name',
    );

    final blocks = <Block>[];
    for (final bRow in blockRows) {
      final blockId = bRow[0] as String;
      final blockName = bRow[1] as String;
      final blockActive = bRow[2] as bool;

      final roomWhere = includeInactive
          ? 'WHERE r.block_id = @blockId'
          : 'WHERE r.block_id = @blockId AND r.is_active = TRUE';
      final roomRows = await Database.query(
        'SELECT r.id, r.block_id, r.room_number, r.room_type, r.is_active '
        'FROM rooms r $roomWhere ORDER BY r.room_number',
        parameters: {'blockId': blockId},
      );

      final rooms = <Room>[];
      for (final rRow in roomRows) {
        final roomId = rRow[0] as String;
        final bedWhere = includeInactive
            ? 'WHERE room_id = @roomId'
            : 'WHERE room_id = @roomId AND is_active = TRUE';
        final bedRows = await Database.query(
          'SELECT id, room_id, bed_label, is_occupied, is_active '
          'FROM beds $bedWhere ORDER BY bed_label',
          parameters: {'roomId': roomId},
        );

        final beds = bedRows
            .map((bedRow) => Bed(
                  id: bedRow[0] as String,
                  roomId: bedRow[1] as String,
                  bedLabel: bedRow[2] as String,
                  isOccupied: bedRow[3] as bool,
                  isActive: bedRow[4] as bool,
                ))
            .toList();

        rooms.add(Room(
          id: roomId,
          blockId: rRow[1] as String,
          roomNumber: rRow[2] as String,
          roomType: rRow[3] as String,
          isActive: rRow[4] as bool,
          beds: beds,
        ));
      }

      blocks.add(Block(
        id: blockId,
        name: blockName,
        isActive: blockActive,
        rooms: rooms,
      ));
    }

    return blocks;
  }

  /// Creates a new block. Throws DUPLICATE_NAME if the name is taken.
  Future<Block> createBlock(String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty || trimmed.length > 100) {
      throw const AccommodationException.validationError(
        message: 'Block name must be between 1 and 100 characters.',
      );
    }
    final existing = await Database.query(
      'SELECT id FROM blocks WHERE name = @name',
      parameters: {'name': trimmed},
    );
    if (existing.isNotEmpty) {
      throw const AccommodationException.duplicateName(
        message: 'A block with this name already exists.',
      );
    }
    final id = _uuid.v4();
    await Database.query(
      'INSERT INTO blocks (id, name, is_active) VALUES (@id, @name, TRUE)',
      parameters: {'id': id, 'name': trimmed},
    );
    return Block(id: id, name: trimmed);
  }

  /// Renames and/or (de)activates a block. Deactivation is blocked while any
  /// active bed in the block is occupied.
  Future<Block> updateBlock(
    String id, {
    String? name,
    bool? isActive,
  }) async {
    final rows = await Database.query(
      'SELECT id, name, is_active FROM blocks WHERE id = @id',
      parameters: {'id': id},
    );
    if (rows.isEmpty) {
      throw const AccommodationException.notFound(message: 'Block not found.');
    }

    if (name != null) {
      final trimmed = name.trim();
      if (trimmed.isEmpty || trimmed.length > 100) {
        throw const AccommodationException.validationError(
          message: 'Block name must be between 1 and 100 characters.',
        );
      }
      final dup = await Database.query(
        'SELECT id FROM blocks WHERE name = @name AND id <> @id',
        parameters: {'name': trimmed, 'id': id},
      );
      if (dup.isNotEmpty) {
        throw const AccommodationException.duplicateName(
          message: 'A block with this name already exists.',
        );
      }
      await Database.query(
        'UPDATE blocks SET name = @name WHERE id = @id',
        parameters: {'name': trimmed, 'id': id},
      );
    }

    if (isActive == false) {
      final occupied = await Database.query(
        'SELECT COUNT(*) FROM beds b '
        'JOIN rooms r ON r.id = b.room_id '
        'WHERE r.block_id = @id AND b.is_occupied = TRUE',
        parameters: {'id': id},
      );
      if ((occupied.first[0] as int) > 0) {
        throw const AccommodationException.structureInUse(
          message: 'Cannot deactivate a block with occupied beds.',
        );
      }
    }
    if (isActive != null) {
      await Database.query(
        'UPDATE blocks SET is_active = @active WHERE id = @id',
        parameters: {'active': isActive, 'id': id},
      );
    }

    final updated = await Database.query(
      'SELECT id, name, is_active FROM blocks WHERE id = @id',
      parameters: {'id': id},
    );
    return Block(
      id: updated.first[0] as String,
      name: updated.first[1] as String,
      isActive: updated.first[2] as bool,
    );
  }

  /// Creates a room and auto-provisions its beds from the room type.
  Future<Room> createRoom({
    required String blockId,
    required String roomNumber,
    required String roomType,
  }) async {
    if (roomType != 'single' && roomType != 'twin_sharing') {
      throw const AccommodationException.validationError(
        message: 'Room type must be "single" or "twin_sharing".',
      );
    }
    final trimmed = roomNumber.trim();
    if (trimmed.isEmpty || trimmed.length > 50) {
      throw const AccommodationException.validationError(
        message: 'Room number must be between 1 and 50 characters.',
      );
    }

    final block = await Database.query(
      'SELECT id FROM blocks WHERE id = @id',
      parameters: {'id': blockId},
    );
    if (block.isEmpty) {
      throw const AccommodationException.notFound(message: 'Block not found.');
    }

    final dup = await Database.query(
      'SELECT id FROM rooms WHERE block_id = @blockId AND room_number = @num',
      parameters: {'blockId': blockId, 'num': trimmed},
    );
    if (dup.isNotEmpty) {
      throw const AccommodationException.duplicateName(
        message: 'A room with this number already exists in this block.',
      );
    }

    final roomId = _uuid.v4();
    final labels = bedLabelsForRoomType(roomType);
    final beds = <Bed>[];
    await Database.transaction((session) async {
      await session.execute(
        Sql.named(
          'INSERT INTO rooms (id, block_id, room_number, room_type, is_active) '
          'VALUES (@id, @blockId, @num, @type, TRUE)',
        ),
        parameters: {
          'id': roomId,
          'blockId': blockId,
          'num': trimmed,
          'type': roomType,
        },
      );
      for (final label in labels) {
        final bedId = _uuid.v4();
        await session.execute(
          Sql.named(
            'INSERT INTO beds (id, room_id, bed_label, is_occupied, is_active) '
            'VALUES (@id, @roomId, @label, FALSE, TRUE)',
          ),
          parameters: {'id': bedId, 'roomId': roomId, 'label': label},
        );
        beds.add(Bed(
          id: bedId,
          roomId: roomId,
          bedLabel: label,
          isOccupied: false,
        ));
      }
    });

    return Room(
      id: roomId,
      blockId: blockId,
      roomNumber: trimmed,
      roomType: roomType,
      beds: beds,
    );
  }

  /// Renames, retypes, and/or (de)activates a room. Type change and
  /// deactivation are blocked while any bed in the room is occupied. Type
  /// change reconciles beds via activate/deactivate/create (never delete).
  Future<Room> updateRoom(
    String id, {
    String? roomNumber,
    String? roomType,
    bool? isActive,
  }) async {
    final rows = await Database.query(
      'SELECT id, block_id, room_number, room_type, is_active '
      'FROM rooms WHERE id = @id',
      parameters: {'id': id},
    );
    if (rows.isEmpty) {
      throw const AccommodationException.notFound(message: 'Room not found.');
    }
    final blockId = rows.first[1] as String;

    Future<bool> hasOccupied() async {
      final r = await Database.query(
        'SELECT COUNT(*) FROM beds WHERE room_id = @id AND is_occupied = TRUE',
        parameters: {'id': id},
      );
      return (r.first[0] as int) > 0;
    }

    if (roomNumber != null) {
      final trimmed = roomNumber.trim();
      if (trimmed.isEmpty || trimmed.length > 50) {
        throw const AccommodationException.validationError(
          message: 'Room number must be between 1 and 50 characters.',
        );
      }
      final dup = await Database.query(
        'SELECT id FROM rooms '
        'WHERE block_id = @blockId AND room_number = @num AND id <> @id',
        parameters: {'blockId': blockId, 'num': trimmed, 'id': id},
      );
      if (dup.isNotEmpty) {
        throw const AccommodationException.duplicateName(
          message: 'A room with this number already exists in this block.',
        );
      }
      await Database.query(
        'UPDATE rooms SET room_number = @num WHERE id = @id',
        parameters: {'num': trimmed, 'id': id},
      );
    }

    if (roomType != null) {
      if (roomType != 'single' && roomType != 'twin_sharing') {
        throw const AccommodationException.validationError(
          message: 'Room type must be "single" or "twin_sharing".',
        );
      }
      if (await hasOccupied()) {
        throw const AccommodationException.structureInUse(
          message: 'Cannot change room type while a bed is occupied.',
        );
      }
      final bedRows = await Database.query(
        'SELECT bed_label, is_active FROM beds WHERE room_id = @id',
        parameters: {'id': id},
      );
      final activeLabels = <String>{};
      final inactiveLabels = <String>{};
      for (final b in bedRows) {
        final label = b[0] as String;
        (b[1] as bool ? activeLabels : inactiveLabels).add(label);
      }
      final plan = reconcileBeds(
        newRoomType: roomType,
        activeLabels: activeLabels,
        inactiveLabels: inactiveLabels,
      );
      await Database.transaction((session) async {
        await session.execute(
          Sql.named('UPDATE rooms SET room_type = @type WHERE id = @id'),
          parameters: {'type': roomType, 'id': id},
        );
        for (final label in plan.toDeactivate) {
          await session.execute(
            Sql.named(
              'UPDATE beds SET is_active = FALSE '
              'WHERE room_id = @id AND bed_label = @label',
            ),
            parameters: {'id': id, 'label': label},
          );
        }
        for (final label in plan.toActivate) {
          await session.execute(
            Sql.named(
              'UPDATE beds SET is_active = TRUE '
              'WHERE room_id = @id AND bed_label = @label',
            ),
            parameters: {'id': id, 'label': label},
          );
        }
        for (final label in plan.toCreate) {
          await session.execute(
            Sql.named(
              'INSERT INTO beds (id, room_id, bed_label, is_occupied, is_active) '
              'VALUES (@bedId, @id, @label, FALSE, TRUE)',
            ),
            parameters: {'bedId': _uuid.v4(), 'id': id, 'label': label},
          );
        }
      });
    }

    if (isActive == false) {
      if (await hasOccupied()) {
        throw const AccommodationException.structureInUse(
          message: 'Cannot deactivate a room with occupied beds.',
        );
      }
    }
    if (isActive != null) {
      await Database.query(
        'UPDATE rooms SET is_active = @active WHERE id = @id',
        parameters: {'active': isActive, 'id': id},
      );
    }

    final refreshed = await listRooms(includeInactive: true).then(
      (list) => list.firstWhere((r) => r.id == id),
    );
    return refreshed;
  }

  /// Returns rooms filtered by blockId (if provided), with nested beds.
  Future<List<Room>> listRooms({
    String? blockId,
    String? roomType,
    bool includeInactive = false,
  }) async {
    final where = <String>[];
    final params = <String, dynamic>{};
    if (blockId != null) {
      where.add('r.block_id = @blockId');
      params['blockId'] = blockId;
    }
    if (roomType != null && roomType.isNotEmpty) {
      where.add('r.room_type = @roomType');
      params['roomType'] = roomType;
    }
    if (!includeInactive) where.add('r.is_active = TRUE');
    final whereClause = where.isEmpty ? '' : 'WHERE ${where.join(' AND ')}';

    final roomRows = await Database.query(
      'SELECT r.id, r.block_id, r.room_number, r.room_type, r.is_active '
      'FROM rooms r $whereClause ORDER BY r.room_number',
      parameters: params,
    );

    final rooms = <Room>[];
    for (final rRow in roomRows) {
      final roomId = rRow[0] as String;
      final bedWhere = includeInactive
          ? 'WHERE room_id = @roomId'
          : 'WHERE room_id = @roomId AND is_active = TRUE';
      final bedRows = await Database.query(
        'SELECT id, room_id, bed_label, is_occupied, is_active '
        'FROM beds $bedWhere ORDER BY bed_label',
        parameters: {'roomId': roomId},
      );

      final beds = bedRows
          .map((bedRow) => Bed(
                id: bedRow[0] as String,
                roomId: bedRow[1] as String,
                bedLabel: bedRow[2] as String,
                isOccupied: bedRow[3] as bool,
                isActive: bedRow[4] as bool,
              ))
          .toList();

      rooms.add(Room(
        id: roomId,
        blockId: rRow[1] as String,
        roomNumber: rRow[2] as String,
        roomType: rRow[3] as String,
        isActive: rRow[4] as bool,
        beds: beds,
      ));
    }

    return rooms;
  }

  /// Returns beds filtered by roomId (if provided).
  Future<List<Bed>> listBeds({
    String? roomId,
    bool includeInactive = false,
  }) async {
    final where = <String>[];
    final params = <String, dynamic>{};
    if (roomId != null) {
      where.add('room_id = @roomId');
      params['roomId'] = roomId;
    }
    if (!includeInactive) where.add('is_active = TRUE');
    final whereClause = where.isEmpty ? '' : 'WHERE ${where.join(' AND ')}';

    final rows = await Database.query(
      'SELECT id, room_id, bed_label, is_occupied, is_active FROM beds '
      '$whereClause ORDER BY bed_label',
      parameters: params,
    );

    return rows
        .map((row) => Bed(
              id: row[0] as String,
              roomId: row[1] as String,
              bedLabel: row[2] as String,
              isOccupied: row[3] as bool,
              isActive: row[4] as bool,
            ))
        .toList();
  }

  // ---------------------------------------------------------------------------
  // Application Submission
  // ---------------------------------------------------------------------------

  /// Room types accepted for a monthly-room application.
  static const _validRoomTypes = {'single', 'twin_sharing'};

  /// Statuses that count as "active/pending" for the single-application
  /// constraint (a student may not have two live applications at once).
  static const _activeOrPendingStatuses = [
    'pending_payment',
    'submitted',
    'approved',
    'checked_in',
  ];

  /// Submits a new monthly-room accommodation application after validating
  /// all constraints, and creates its unpaid deposit fee.
  ///
  /// Checks (in order):
  /// 1. Application window must be open.
  /// 2. No active/pending application already exists for this student.
  /// 3. `roomType` must be 'single' or 'twin_sharing'.
  /// 4. `tenancyEnd` must be after `tenancyStart`.
  /// 5. `tenancyStart` must be today or a future date.
  ///
  /// Inserts the application (status `pending_payment`) and a single unpaid
  /// `deposit` fee (amount = [RoomPricing.monthlyRate]) in one transaction.
  Future<({AccommodationApplication app, String depositFeeId})>
      submitApplication({
    required String studentId,
    required String roomType,
    required DateTime tenancyStart,
    required DateTime tenancyEnd,
  }) async {
    // 1. Check window is open
    final settingsRows = await Database.query(
      "SELECT value FROM accommodation_settings WHERE key = 'applications_open'",
    );
    final isOpen = settingsRows.isNotEmpty && settingsRows.first[0] == 'true';
    if (!isOpen) {
      throw const AccommodationException.windowClosed();
    }

    // Get current window_id
    final windowRows = await Database.query(
      "SELECT value FROM accommodation_settings WHERE key = 'window_id'",
    );
    final windowId =
        windowRows.isNotEmpty ? windowRows.first[0] as String : null;

    // 2. Check no active/pending application already exists
    final activeRows = await Database.query(
      'SELECT id FROM accommodation_applications '
      'WHERE student_id = @studentId '
      'AND status = ANY(@statuses) '
      'LIMIT 1',
      parameters: {
        'studentId': studentId,
        'statuses': _activeOrPendingStatuses,
      },
    );
    if (activeRows.isNotEmpty) {
      throw const AccommodationException.activeApplicationExists();
    }

    // 3. Validate room type
    if (!_validRoomTypes.contains(roomType)) {
      throw const AccommodationException.validationError(
        message: 'Room type must be "single" or "twin_sharing".',
      );
    }

    // 4 & 5. Validate dates
    final today = DateTime.now().toUtc();
    final todayDate = DateTime(today.year, today.month, today.day);
    final start =
        DateTime(tenancyStart.year, tenancyStart.month, tenancyStart.day);
    final end = DateTime(tenancyEnd.year, tenancyEnd.month, tenancyEnd.day);

    if (start.isBefore(todayDate)) {
      throw const AccommodationException.validationError(
        message: 'Tenancy start date must be today or a future date.',
      );
    }
    if (!end.isAfter(start)) {
      throw const AccommodationException.validationError(
        message: 'Tenancy end date must be after tenancy start date.',
      );
    }

    // 6. Insert the application + deposit fee in one transaction.
    final id = _uuid.v4();
    final feeId = _uuid.v4();
    final now = DateTime.now().toUtc();
    final depositAmount = RoomPricing.monthlyRate(roomType);

    await Database.transaction((session) async {
      await session.execute(
        Sql.named(
          'INSERT INTO accommodation_applications '
          '(id, student_id, room_type, status, tenancy_start, tenancy_end, '
          'window_id, created_at, updated_at) '
          'VALUES (@id, @studentId, @roomType, @status, @start, @end, '
          '@windowId, @now, @now)',
        ),
        parameters: {
          'id': id,
          'studentId': studentId,
          'roomType': roomType,
          'status': 'pending_payment',
          'start': start,
          'end': end,
          'windowId': windowId,
          'now': now,
        },
      );
      await session.execute(
        Sql.named(
          'INSERT INTO accommodation_fees '
          '(id, application_id, student_id, kind, period_month, amount, '
          "currency, status, created_at) "
          "VALUES (@id, @appId, @studentId, 'deposit', NULL, @amount, "
          "'myr', 'unpaid', @now)",
        ),
        parameters: {
          'id': feeId,
          'appId': id,
          'studentId': studentId,
          'amount': depositAmount,
          'now': now,
        },
      );
    });

    final app = AccommodationApplication(
      id: id,
      studentId: studentId,
      roomType: roomType,
      status: 'pending_payment',
      tenancyStart: start,
      tenancyEnd: end,
      windowId: windowId,
      createdAt: now,
      updatedAt: now,
    );

    return (app: app, depositFeeId: feeId);
  }

  // ---------------------------------------------------------------------------
  // Fee ledger
  // ---------------------------------------------------------------------------

  /// Lazily accrues any monthly-rent fees that have come due for [app],
  /// inserting one row per elapsed period (idempotent via
  /// `ON CONFLICT (application_id, kind, period_month) DO NOTHING`).
  Future<void> accrueMonthlyFees(AccommodationApplication app) async {
    final start = app.tenancyStart;
    final end = app.tenancyEnd;
    if (start == null || end == null) return;

    final now = DateTime.now().toUtc();
    final periods = monthlyRentPeriods(
      tenancyStart: start,
      tenancyEnd: end,
      now: now,
    );
    if (periods.isEmpty) return;

    final amount = RoomPricing.monthlyRate(app.roomType);
    await Database.transaction((session) async {
      for (final period in periods) {
        await session.execute(
          Sql.named(
            'INSERT INTO accommodation_fees '
            '(id, application_id, student_id, kind, period_month, amount, '
            "currency, status, created_at) "
            "VALUES (@id, @appId, @studentId, 'monthly_rent', @period, "
            "@amount, 'myr', 'unpaid', @now) "
            'ON CONFLICT (application_id, kind, period_month) DO NOTHING',
          ),
          parameters: {
            'id': _uuid.v4(),
            'appId': app.id,
            'studentId': app.studentId,
            'period': period,
            'amount': amount,
            'now': now,
          },
        );
      }
    });
  }

  /// Returns [studentId]'s fees, newest first, after accruing any due
  /// monthly-rent fees for their non-terminal applications.
  Future<List<Fee>> getStudentFees(String studentId) async {
    final appRows = await Database.query(
      'SELECT id, student_id, room_type, status, tenancy_start, tenancy_end, '
      'assigned_block_id, assigned_room_id, assigned_bed_id, '
      'rejection_reason, window_id, created_at, updated_at '
      'FROM accommodation_applications '
      "WHERE student_id = @studentId "
      "AND status NOT IN ('checked_out', 'rejected')",
      parameters: {'studentId': studentId},
    );

    for (final row in appRows) {
      await accrueMonthlyFees(AccommodationApplication(
        id: row[0] as String,
        studentId: row[1] as String,
        roomType: row[2] as String,
        status: row[3] as String,
        tenancyStart:
            row[4] != null ? DateTime.parse(row[4].toString()) : null,
        tenancyEnd:
            row[5] != null ? DateTime.parse(row[5].toString()) : null,
        assignedBlockId: row[6] as String?,
        assignedRoomId: row[7] as String?,
        assignedBedId: row[8] as String?,
        rejectionReason: row[9] as String?,
        windowId: row[10] as String?,
        createdAt: row[11] as DateTime,
        updatedAt: row[12] as DateTime,
      ));
    }

    final feeRows = await Database.query(
      'SELECT id, application_id, student_id, kind, period_month, amount, '
      'currency, status, paid_at, refunded_at, created_at '
      'FROM accommodation_fees '
      'WHERE student_id = @studentId '
      'ORDER BY created_at DESC',
      parameters: {'studentId': studentId},
    );

    return feeRows.map(_rowToFee).toList();
  }

  /// Admin: returns [applicationId]'s fees, newest first, after accruing any
  /// due monthly-rent fees for it.
  Future<List<Fee>> getApplicationFees(String applicationId) async {
    final app = await getApplication(
      applicationId,
      userId: '',
      role: 'admin',
    );
    await accrueMonthlyFees(app);

    final feeRows = await Database.query(
      'SELECT id, application_id, student_id, kind, period_month, amount, '
      'currency, status, paid_at, refunded_at, created_at '
      'FROM accommodation_fees '
      'WHERE application_id = @applicationId '
      'ORDER BY created_at DESC',
      parameters: {'applicationId': applicationId},
    );

    return feeRows.map(_rowToFee).toList();
  }

  /// Marks the fee identified by its primary key [feeId] as paid (idempotent:
  /// a no-op if it is not currently `unpaid`), recording [paymentIntentId].
  /// [sessionId], if provided, is stored via `COALESCE` so it never
  /// overwrites an existing `stripe_session_id` with `NULL`.
  ///
  /// [feeId] must come from trusted webhook metadata (`metadata.fee_id`),
  /// not the checkout session id — `createCheckoutSession` overwrites
  /// `stripe_session_id` on every checkout attempt for the same fee, so
  /// matching on session id can silently miss a completed earlier session.
  ///
  /// If the fee is the application's deposit, transitions the application
  /// `pending_payment` → `submitted`.
  Future<void> markFeePaid({
    required String feeId,
    required String paymentIntentId,
    String? sessionId,
  }) async {
    final now = DateTime.now().toUtc();
    await Database.transaction((session) async {
      final rows = await session.execute(
        Sql.named(
          'UPDATE accommodation_fees '
          "SET status = 'paid', paid_at = @now, "
          'stripe_payment_intent_id = @intentId, '
          'stripe_session_id = COALESCE(@sessionId, stripe_session_id) '
          "WHERE id = @feeId AND status = 'unpaid' "
          'RETURNING id, application_id, kind',
        ),
        parameters: {
          'now': now,
          'intentId': paymentIntentId,
          'sessionId': sessionId,
          'feeId': feeId,
        },
      );

      if (rows.isEmpty) return; // already paid or unknown fee: no-op

      final applicationId = rows.first[1] as String;
      final kind = rows.first[2] as String;
      if (kind == 'deposit') {
        await session.execute(
          Sql.named(
            'UPDATE accommodation_applications '
            "SET status = 'submitted', updated_at = @now "
            "WHERE id = @id AND status = 'pending_payment'",
          ),
          parameters: {'id': applicationId, 'now': now},
        );
      }
    });
  }

  /// Returns the application's paid deposit fee's `stripe_payment_intent_id`,
  /// or `null` if no deposit fee is currently `paid`. Read-only — performs no
  /// mutation. The caller (PaymentService) is responsible for confirming the
  /// Stripe refund before calling [markDepositRefunded].
  Future<String?> getPaidDepositIntentId(String applicationId) async {
    final rows = await Database.query(
      'SELECT stripe_payment_intent_id FROM accommodation_fees '
      "WHERE application_id = @applicationId AND kind = 'deposit' "
      "AND status = 'paid'",
      parameters: {'applicationId': applicationId},
    );
    if (rows.isEmpty) return null;
    return rows.first[0] as String?;
  }

  /// Marks the application's paid deposit fee `refunded` (idempotent: a
  /// no-op if the deposit is not currently `paid`). Should only be called
  /// after the Stripe refund API call has been confirmed successful.
  Future<void> markDepositRefunded(String applicationId) async {
    final now = DateTime.now().toUtc();
    await Database.query(
      'UPDATE accommodation_fees '
      "SET status = 'refunded', refunded_at = @now "
      "WHERE application_id = @applicationId AND kind = 'deposit' "
      "AND status = 'paid'",
      parameters: {'applicationId': applicationId, 'now': now},
    );
  }

  /// Returns a single fee by id, or `null` if not found.
  Future<Fee?> getFeeById(String feeId) async {
    final rows = await Database.query(
      'SELECT id, application_id, student_id, kind, period_month, amount, '
      'currency, status, paid_at, refunded_at, created_at '
      'FROM accommodation_fees WHERE id = @id',
      parameters: {'id': feeId},
    );
    if (rows.isEmpty) return null;
    return _rowToFee(rows.first);
  }

  // ---------------------------------------------------------------------------
  // Application Listing (Admin)
  // ---------------------------------------------------------------------------

  /// Returns a paginated, filterable list of applications for admin use.
  ///
  /// Filters:
  /// - [status]: filter by application status
  /// - [roomType]: filter by 'single' or 'twin_sharing'
  ///
  /// Returns a map with 'applications' (list) and 'meta' (pagination info).
  Future<Map<String, dynamic>> listApplications({
    required int page,
    required int limit,
    String? status,
    String? roomType,
  }) async {
    final where = <String>[];
    final params = <String, dynamic>{};

    if (status != null && status.isNotEmpty) {
      where.add('a.status = @status');
      params['status'] = status;
    }

    if (roomType != null && roomType.isNotEmpty) {
      where.add('a.room_type = @roomType');
      params['roomType'] = roomType;
    }

    final whereClause = where.isEmpty ? '' : 'WHERE ${where.join(' AND ')}';

    // Count query
    final countResult = await Database.query(
      'SELECT COUNT(*) FROM accommodation_applications a $whereClause',
      parameters: params,
    );
    final totalItems = countResult.first[0] as int;

    // Data query with pagination
    final offset = (page - 1) * limit;
    final dataParams = Map<String, dynamic>.from(params)
      ..['limit'] = limit
      ..['offset'] = offset;

    final rows = await Database.query(
      'SELECT a.id, a.student_id, a.room_type, a.status, '
      'a.tenancy_start, a.tenancy_end, '
      'a.assigned_block_id, a.assigned_room_id, a.assigned_bed_id, '
      'a.rejection_reason, a.window_id, a.created_at, a.updated_at, '
      'b.name AS assigned_block_name, r.room_number AS assigned_room_number, '
      'bed.bed_label AS assigned_bed_label, u.name AS student_name '
      'FROM accommodation_applications a '
      'LEFT JOIN blocks b ON b.id = a.assigned_block_id '
      'LEFT JOIN rooms r ON r.id = a.assigned_room_id '
      'LEFT JOIN beds bed ON bed.id = a.assigned_bed_id '
      'LEFT JOIN users u ON u.id = a.student_id '
      '$whereClause '
      'ORDER BY a.created_at DESC '
      'LIMIT @limit OFFSET @offset',
      parameters: dataParams,
    );

    final applications = rows.map(_rowToApplication).toList();

    final totalPages = totalItems == 0 ? 1 : (totalItems / limit).ceil();

    return {
      'applications': applications,
      'meta': {
        'currentPage': page,
        'limit': limit,
        'totalItems': totalItems,
        'totalPages': totalPages,
      },
    };
  }

  // ---------------------------------------------------------------------------
  // Approval / Rejection
  // ---------------------------------------------------------------------------

  /// Approves a submitted application and atomically assigns a bed.
  ///
  /// The admin chooses a room; the service claims the lowest-labelled free,
  /// active bed in that room using a conditional UPDATE. If the room has no
  /// free bed (e.g. a race between selection and confirmation), throws
  /// ROOM_FULL.
  Future<AccommodationApplication> approveApplication(
    String id, {
    required String roomId,
  }) async {
    // 1. Fetch application
    final rows = await Database.query(
      'SELECT a.id, a.student_id, a.room_type, a.status, '
      'a.tenancy_start, a.tenancy_end, '
      'a.assigned_block_id, a.assigned_room_id, a.assigned_bed_id, '
      'a.rejection_reason, a.window_id, a.created_at, a.updated_at, '
      'b.name AS assigned_block_name, r.room_number AS assigned_room_number, '
      'bed.bed_label AS assigned_bed_label, u.name AS student_name '
      'FROM accommodation_applications a '
      'LEFT JOIN blocks b ON b.id = a.assigned_block_id '
      'LEFT JOIN rooms r ON r.id = a.assigned_room_id '
      'LEFT JOIN beds bed ON bed.id = a.assigned_bed_id '
      'LEFT JOIN users u ON u.id = a.student_id '
      'WHERE a.id = @id',
      parameters: {'id': id},
    );

    if (rows.isEmpty) {
      throw const AccommodationException.notFound(
        message: 'Application not found.',
      );
    }

    final application = _rowToApplication(rows.first);

    // 2. Verify status is 'submitted'
    if (application.status != 'submitted') {
      throw AccommodationException.invalidTransition(
        message:
            'Cannot approve: application status is "${application.status}".',
      );
    }

    // 3. Fetch room to get block_id and confirm it exists.
    final roomRows = await Database.query(
      'SELECT r.id, r.block_id FROM rooms r WHERE r.id = @roomId',
      parameters: {'roomId': roomId},
    );

    if (roomRows.isEmpty) {
      throw const AccommodationException.notFound(
        message: 'Room not found.',
      );
    }

    final blockId = roomRows.first[1] as String;

    // 4. Transaction: atomic room-scoped bed claim + application update
    final now = DateTime.now().toUtc();
    await Database.transaction((session) async {
      // 4a. Claim the lowest-labelled free, active bed in the room.
      final claim = await session.execute(
        Sql.named(
          'UPDATE beds SET is_occupied = TRUE '
          'WHERE id = ('
          '  SELECT id FROM beds '
          '  WHERE room_id = @roomId AND is_occupied = FALSE '
          '    AND is_active = TRUE '
          '  ORDER BY bed_label '
          '  LIMIT 1 FOR UPDATE SKIP LOCKED'
          ') '
          'RETURNING id',
        ),
        parameters: {'roomId': roomId},
      );

      // 4b. No row returned → the room is full.
      if (claim.isEmpty) {
        throw const AccommodationException.roomFull();
      }
      final bedId = claim.first[0] as String;

      // 4c. Update application status and assignment fields
      await session.execute(
        Sql.named(
          'UPDATE accommodation_applications '
          "SET status = 'approved', "
          'assigned_block_id = @blockId, '
          'assigned_room_id = @roomId, '
          'assigned_bed_id = @bedId, '
          'updated_at = @now '
          'WHERE id = @id',
        ),
        parameters: {
          'blockId': blockId,
          'roomId': roomId,
          'bedId': bedId,
          'now': now,
          'id': id,
        },
      );
    });

    // 5. Return updated application with joined fields
    // Re-fetch to get joined block/room/bed names
    final updatedRows = await Database.query(
      'SELECT a.id, a.student_id, a.room_type, a.status, '
      'a.tenancy_start, a.tenancy_end, '
      'a.assigned_block_id, a.assigned_room_id, a.assigned_bed_id, '
      'a.rejection_reason, a.window_id, a.created_at, a.updated_at, '
      'b.name AS assigned_block_name, r.room_number AS assigned_room_number, '
      'bed.bed_label AS assigned_bed_label, u.name AS student_name '
      'FROM accommodation_applications a '
      'LEFT JOIN blocks b ON b.id = a.assigned_block_id '
      'LEFT JOIN rooms r ON r.id = a.assigned_room_id '
      'LEFT JOIN beds bed ON bed.id = a.assigned_bed_id '
      'LEFT JOIN users u ON u.id = a.student_id '
      'WHERE a.id = @id',
      parameters: {'id': id},
    );

    return _rowToApplication(updatedRows.first);
  }

  /// Rejects a submitted application with a mandatory reason.
  ///
  /// Reason must be 1-500 non-whitespace-only characters after trimming.
  Future<AccommodationApplication> rejectApplication(
    String id, {
    required String reason,
  }) async {
    // 1. Validate reason
    final trimmed = reason.trim();
    if (trimmed.isEmpty || trimmed.length > 500) {
      throw const AccommodationException.validationError(
        message:
            'Rejection reason must be between 1 and 500 characters.',
      );
    }

    // 2. Fetch application
    final rows = await Database.query(
      'SELECT a.id, a.student_id, a.room_type, a.status, '
      'a.tenancy_start, a.tenancy_end, '
      'a.assigned_block_id, a.assigned_room_id, a.assigned_bed_id, '
      'a.rejection_reason, a.window_id, a.created_at, a.updated_at, '
      'b.name AS assigned_block_name, r.room_number AS assigned_room_number, '
      'bed.bed_label AS assigned_bed_label, u.name AS student_name '
      'FROM accommodation_applications a '
      'LEFT JOIN blocks b ON b.id = a.assigned_block_id '
      'LEFT JOIN rooms r ON r.id = a.assigned_room_id '
      'LEFT JOIN beds bed ON bed.id = a.assigned_bed_id '
      'LEFT JOIN users u ON u.id = a.student_id '
      'WHERE a.id = @id',
      parameters: {'id': id},
    );

    if (rows.isEmpty) {
      throw const AccommodationException.notFound(
        message: 'Application not found.',
      );
    }

    final application = _rowToApplication(rows.first);

    // 3. Verify status is 'submitted'
    if (application.status != 'submitted') {
      throw AccommodationException.invalidTransition(
        message:
            'Cannot reject: application status is "${application.status}".',
      );
    }

    // 4. Update status and store reason
    final now = DateTime.now().toUtc();
    await Database.query(
      'UPDATE accommodation_applications '
      "SET status = 'rejected', rejection_reason = @reason, updated_at = @now "
      'WHERE id = @id',
      parameters: {'id': id, 'reason': reason, 'now': now},
    );

    // 5. Return updated application
    return application.copyWith(
      status: 'rejected',
      rejectionReason: reason,
      updatedAt: now,
    );
  }

  // ---------------------------------------------------------------------------
  // Structure: Blocks, Rooms, Occupancy
  // ---------------------------------------------------------------------------

  /// Returns rooms in a block with occupied/total bed counts.
  /// Each entry: { 'roomId', 'roomNumber', 'roomType', 'occupied', 'total' }
  Future<List<Map<String, dynamic>>> getOccupancy(String blockId) async {
    // Verify block exists
    final blockCheck = await Database.query(
      'SELECT id FROM blocks WHERE id = @blockId',
      parameters: {'blockId': blockId},
    );
    if (blockCheck.isEmpty) {
      throw const AccommodationException.notFound(
        message: 'Block not found.',
      );
    }

    final result = await Database.query(
      'SELECT r.id, r.room_number, r.room_type, '
      'b.id AS bed_id, b.bed_label, b.is_occupied, '
      'a.student_id, u.name AS student_name '
      'FROM rooms r '
      'LEFT JOIN beds b ON b.room_id = r.id '
      'LEFT JOIN accommodation_applications a '
      "ON a.assigned_bed_id = b.id AND a.status IN ('approved', 'checked_in') "
      'LEFT JOIN users u ON u.id = a.student_id '
      'WHERE r.block_id = @blockId '
      'ORDER BY r.room_number, b.bed_label',
      parameters: {'blockId': blockId},
    );

    final rows = result
        .map((row) => OccupancyRow(
              roomId: row[0] as String,
              roomNumber: row[1] as String,
              roomType: row[2] as String,
              bedId: row[3] as String?,
              bedOccupied: (row[5] as bool?) ?? false,
              occupantStudentId: row[6] as String?,
              occupantName: row[7] as String?,
              occupantBedLabel: row[4] as String?,
            ))
        .toList();

    return aggregateOccupancy(rows);
  }

  // ---------------------------------------------------------------------------
  // Student Queries
  // ---------------------------------------------------------------------------

  /// Returns active applications and history for a student.
  /// Active: status in ('pending_payment', 'submitted', 'approved',
  /// 'checked_in').
  /// History: status in ('checked_out', 'rejected'), ordered by created_at DESC.
  Future<Map<String, List<AccommodationApplication>>> getStudentApplications(
    String studentId,
  ) async {
    final activeRows = await Database.query(
      'SELECT a.id, a.student_id, a.room_type, a.status, '
      'a.tenancy_start, a.tenancy_end, '
      'a.assigned_block_id, a.assigned_room_id, a.assigned_bed_id, '
      'a.rejection_reason, a.window_id, a.created_at, a.updated_at, '
      'b.name AS assigned_block_name, r.room_number AS assigned_room_number, '
      'bed.bed_label AS assigned_bed_label, u.name AS student_name '
      'FROM accommodation_applications a '
      'LEFT JOIN blocks b ON b.id = a.assigned_block_id '
      'LEFT JOIN rooms r ON r.id = a.assigned_room_id '
      'LEFT JOIN beds bed ON bed.id = a.assigned_bed_id '
      'LEFT JOIN users u ON u.id = a.student_id '
      "WHERE a.student_id = @studentId AND a.status IN "
      "('pending_payment', 'submitted', 'approved', 'checked_in')",
      parameters: {'studentId': studentId},
    );

    final historyRows = await Database.query(
      'SELECT a.id, a.student_id, a.room_type, a.status, '
      'a.tenancy_start, a.tenancy_end, '
      'a.assigned_block_id, a.assigned_room_id, a.assigned_bed_id, '
      'a.rejection_reason, a.window_id, a.created_at, a.updated_at, '
      'b.name AS assigned_block_name, r.room_number AS assigned_room_number, '
      'bed.bed_label AS assigned_bed_label, u.name AS student_name '
      'FROM accommodation_applications a '
      'LEFT JOIN blocks b ON b.id = a.assigned_block_id '
      'LEFT JOIN rooms r ON r.id = a.assigned_room_id '
      'LEFT JOIN beds bed ON bed.id = a.assigned_bed_id '
      'LEFT JOIN users u ON u.id = a.student_id '
      "WHERE a.student_id = @studentId AND a.status IN ('checked_out', 'rejected') "
      'ORDER BY a.created_at DESC',
      parameters: {'studentId': studentId},
    );

    return {
      'active': activeRows.map(_rowToApplication).toList(),
      'history': historyRows.map(_rowToApplication).toList(),
    };
  }

  /// Returns a single application by id with role-scoping.
  /// Students can only view their own applications; admins can view any.
  Future<AccommodationApplication> getApplication(
    String id, {
    required String userId,
    required String role,
  }) async {
    final rows = await Database.query(
      'SELECT a.id, a.student_id, a.room_type, a.status, '
      'a.tenancy_start, a.tenancy_end, '
      'a.assigned_block_id, a.assigned_room_id, a.assigned_bed_id, '
      'a.rejection_reason, a.window_id, a.created_at, a.updated_at, '
      'b.name AS assigned_block_name, r.room_number AS assigned_room_number, '
      'bed.bed_label AS assigned_bed_label, u.name AS student_name '
      'FROM accommodation_applications a '
      'LEFT JOIN blocks b ON b.id = a.assigned_block_id '
      'LEFT JOIN rooms r ON r.id = a.assigned_room_id '
      'LEFT JOIN beds bed ON bed.id = a.assigned_bed_id '
      'LEFT JOIN users u ON u.id = a.student_id '
      'WHERE a.id = @id',
      parameters: {'id': id},
    );

    if (rows.isEmpty) {
      throw const AccommodationException.notFound(
        message: 'Application not found.',
      );
    }

    final application = _rowToApplication(rows.first);

    if (role == 'student' && application.studentId != userId) {
      throw const AccommodationException.forbidden();
    }

    return application;
  }

  // ---------------------------------------------------------------------------
  // Check-In / Check-Out
  // ---------------------------------------------------------------------------

  /// UUID format regex for validation.
  static final _uuidRegex = RegExp(
    r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
    caseSensitive: false,
  );

  /// Transitions an approved application to checked_in.
  ///
  /// Throws [AccommodationException] with:
  /// - NOT_FOUND if the application doesn't exist or id is invalid UUID format.
  /// - INVALID_TRANSITION if the application is not in 'approved' status.
  Future<AccommodationApplication> checkIn(String applicationId) async {
    if (!_uuidRegex.hasMatch(applicationId)) {
      throw const AccommodationException.notFound(
        message: 'Application not found.',
      );
    }

    // Fetch application with joined fields
    final rows = await Database.query(
      'SELECT a.id, a.student_id, a.room_type, a.status, '
      'a.tenancy_start, a.tenancy_end, '
      'a.assigned_block_id, a.assigned_room_id, a.assigned_bed_id, '
      'a.rejection_reason, a.window_id, a.created_at, a.updated_at, '
      'b.name AS assigned_block_name, r.room_number AS assigned_room_number, '
      'bed.bed_label AS assigned_bed_label, u.name AS student_name '
      'FROM accommodation_applications a '
      'LEFT JOIN blocks b ON b.id = a.assigned_block_id '
      'LEFT JOIN rooms r ON r.id = a.assigned_room_id '
      'LEFT JOIN beds bed ON bed.id = a.assigned_bed_id '
      'LEFT JOIN users u ON u.id = a.student_id '
      'WHERE a.id = @id',
      parameters: {'id': applicationId},
    );

    if (rows.isEmpty) {
      throw const AccommodationException.notFound(
        message: 'Application not found.',
      );
    }

    final application = _rowToApplication(rows.first);

    if (application.status != 'approved') {
      throw AccommodationException.invalidTransition(
        message:
            'Cannot check in: application status is "${application.status}".',
      );
    }

    final now = DateTime.now().toUtc();
    await Database.query(
      'UPDATE accommodation_applications '
      "SET status = 'checked_in', updated_at = @now "
      'WHERE id = @id',
      parameters: {'id': applicationId, 'now': now},
    );

    return application.copyWith(status: 'checked_in', updatedAt: now);
  }

  /// Transitions a checked_in application to checked_out and releases the bed
  /// atomically in a single transaction.
  ///
  /// Throws [AccommodationException] with:
  /// - NOT_FOUND if the application doesn't exist or id is invalid UUID format.
  /// - INVALID_TRANSITION if the application is not in 'checked_in' status.
  Future<AccommodationApplication> checkOut(String applicationId) async {
    if (!_uuidRegex.hasMatch(applicationId)) {
      throw const AccommodationException.notFound(
        message: 'Application not found.',
      );
    }

    // Fetch application with joined fields
    final rows = await Database.query(
      'SELECT a.id, a.student_id, a.room_type, a.status, '
      'a.tenancy_start, a.tenancy_end, '
      'a.assigned_block_id, a.assigned_room_id, a.assigned_bed_id, '
      'a.rejection_reason, a.window_id, a.created_at, a.updated_at, '
      'b.name AS assigned_block_name, r.room_number AS assigned_room_number, '
      'bed.bed_label AS assigned_bed_label, u.name AS student_name '
      'FROM accommodation_applications a '
      'LEFT JOIN blocks b ON b.id = a.assigned_block_id '
      'LEFT JOIN rooms r ON r.id = a.assigned_room_id '
      'LEFT JOIN beds bed ON bed.id = a.assigned_bed_id '
      'LEFT JOIN users u ON u.id = a.student_id '
      'WHERE a.id = @id',
      parameters: {'id': applicationId},
    );

    if (rows.isEmpty) {
      throw const AccommodationException.notFound(
        message: 'Application not found.',
      );
    }

    final application = _rowToApplication(rows.first);

    if (application.status != 'checked_in') {
      throw AccommodationException.invalidTransition(
        message:
            'Cannot check out: application status is "${application.status}".',
      );
    }

    // Atomic: update status + release bed in one transaction
    final now = DateTime.now().toUtc();
    await Database.transaction((session) async {
      await session.execute(
        Sql.named(
          'UPDATE accommodation_applications '
          "SET status = 'checked_out', updated_at = @now "
          'WHERE id = @id',
        ),
        parameters: {'id': applicationId, 'now': now},
      );
      await session.execute(
        Sql.named(
          'UPDATE beds SET is_occupied = FALSE WHERE id = @bedId',
        ),
        parameters: {'bedId': application.assignedBedId},
      );
    });

    return application.copyWith(status: 'checked_out', updatedAt: now);
  }

  // ---------------------------------------------------------------------------
  // Check-in/out QR tokens
  // ---------------------------------------------------------------------------

  static const _tokenTtl = Duration(seconds: 60);
  static final _rng = Random.secure();

  /// Generates a URL-safe random token string (43 chars, base64url no pad).
  String _generateToken() {
    final bytes = List<int>.generate(32, (_) => _rng.nextInt(256));
    return base64UrlEncode(bytes).replaceAll('=', '');
  }

  /// Admin: mints a one-time check-in/out token for an application.
  ///
  /// [action] must be `check_in` or `check_out`. The application must be in
  /// the matching precondition state (`approved` for check_in, `checked_in`
  /// for check_out).
  ///
  /// Throws [AccommodationException]:
  /// - VALIDATION_ERROR if action is not a known value.
  /// - NOT_FOUND if the application does not exist.
  /// - INVALID_TRANSITION if the application is not in the required state.
  ///
  /// Returns `{'token': String, 'expiresAt': String}` (ISO8601 UTC).
  Future<Map<String, dynamic>> createCheckinToken({
    required String applicationId,
    required String action,
  }) async {
    if (action != 'check_in' && action != 'check_out') {
      throw const AccommodationException.validationError(
        message: 'action must be "check_in" or "check_out".',
      );
    }

    final rows = await Database.query(
      'SELECT status FROM accommodation_applications WHERE id = @id',
      parameters: {'id': applicationId},
    );
    if (rows.isEmpty) {
      throw const AccommodationException.notFound(
        message: 'Application not found.',
      );
    }
    final status = rows.first[0] as String;
    final requiredStatus = action == 'check_in' ? 'approved' : 'checked_in';
    if (status != requiredStatus) {
      throw AccommodationException.invalidTransition(
        message: 'Cannot mint $action token: application status is "$status".',
      );
    }

    final token = _generateToken();
    final now = DateTime.now().toUtc();
    final expiresAt = now.add(_tokenTtl);
    await Database.query(
      'INSERT INTO accommodation_checkin_tokens '
      '(token, application_id, action, status, created_at, expires_at) '
      "VALUES (@token, @appId, @action, 'pending', @now, @exp)",
      parameters: {
        'token': token,
        'appId': applicationId,
        'action': action,
        'now': now,
        'exp': expiresAt,
      },
    );

    return {'token': token, 'expiresAt': expiresAt.toIso8601String()};
  }

  /// Admin: returns the current status of a token, applying read-time expiry.
  /// Returns `'pending'`, `'used'`, or `'expired'`. Unknown tokens throw
  /// NOT_FOUND.
  Future<String> getCheckinTokenStatus(String token) async {
    final rows = await Database.query(
      'SELECT status, expires_at FROM accommodation_checkin_tokens '
      'WHERE token = @token',
      parameters: {'token': token},
    );
    if (rows.isEmpty) {
      throw const AccommodationException.notFound(message: 'Token not found.');
    }
    final status = rows.first[0] as String;
    final expiresAt = (rows.first[1] as DateTime).toUtc();
    if (status == 'pending' && DateTime.now().toUtc().isAfter(expiresAt)) {
      return 'expired';
    }
    return status;
  }

  /// Student: redeems a token and commits the check-in/out transition.
  ///
  /// Atomically claims the token (compare-and-set on `status = 'pending'` and
  /// not expired), verifies the logged-in [studentId] owns the application,
  /// then runs the existing [checkIn] / [checkOut] logic.
  ///
  /// Throws [AccommodationException]:
  /// - NOT_FOUND if the token does not exist.
  /// - INVALID_TRANSITION if the token is expired or already used (code
  ///   reused; message distinguishes), or the application state changed.
  /// - FORBIDDEN if the student does not own the application.
  Future<AccommodationApplication> redeemCheckinToken({
    required String token,
    required String studentId,
  }) async {
    // Look up the token first to produce precise errors.
    final rows = await Database.query(
      'SELECT application_id, action, status, expires_at '
      'FROM accommodation_checkin_tokens WHERE token = @token',
      parameters: {'token': token},
    );
    if (rows.isEmpty) {
      throw const AccommodationException.notFound(message: 'Token not found.');
    }
    final applicationId = rows.first[0] as String;
    final action = rows.first[1] as String;
    final status = rows.first[2] as String;
    final expiresAt = (rows.first[3] as DateTime).toUtc();

    if (!isCheckinTokenRedeemable(
      status: status,
      now: DateTime.now().toUtc(),
      expiresAt: expiresAt,
    )) {
      throw const AccommodationException.invalidTransition(
        message: 'This code has expired or was already used.',
      );
    }

    // Ownership check.
    final ownerRows = await Database.query(
      'SELECT student_id FROM accommodation_applications WHERE id = @id',
      parameters: {'id': applicationId},
    );
    if (ownerRows.isEmpty) {
      throw const AccommodationException.notFound(
        message: 'Application not found.',
      );
    }
    if (ownerRows.first[0] as String != studentId) {
      throw const AccommodationException.forbidden(
        message: 'This code does not belong to your application.',
      );
    }

    // Atomically claim the token (guards against a concurrent redeem).
    final now = DateTime.now().toUtc();
    final claimed = await Database.query(
      "UPDATE accommodation_checkin_tokens SET status = 'used', used_at = @now "
      "WHERE token = @token AND status = 'pending' AND expires_at >= @now "
      'RETURNING token',
      parameters: {'token': token, 'now': now},
    );
    if (claimed.isEmpty) {
      throw const AccommodationException.invalidTransition(
        message: 'This code has expired or was already used.',
      );
    }

    // Commit the transition via existing service logic.
    return action == 'check_in'
        ? checkIn(applicationId)
        : checkOut(applicationId);
  }

  // ---------------------------------------------------------------------------
  // Helpers
  // ---------------------------------------------------------------------------

  /// Maps a raw DB row (from the joined application query) to an
  /// [AccommodationApplication] instance.
  AccommodationApplication _rowToApplication(List<dynamic> row) {
    return AccommodationApplication(
      id: row[0] as String,
      studentId: row[1] as String,
      roomType: row[2] as String,
      status: row[3] as String,
      // DATE columns can come back as driver-specific types (e.g. as
      // String); parse defensively so this never crashes the list query.
      tenancyStart: row[4] != null ? DateTime.parse(row[4].toString()) : null,
      tenancyEnd: row[5] != null ? DateTime.parse(row[5].toString()) : null,
      assignedBlockId: row[6] as String?,
      assignedRoomId: row[7] as String?,
      assignedBedId: row[8] as String?,
      rejectionReason: row[9] as String?,
      windowId: row[10] as String?,
      createdAt: row[11] as DateTime,
      updatedAt: row[12] as DateTime,
      assignedBlockName: row[13] as String?,
      assignedRoomNumber: row[14] as String?,
      assignedBedLabel: row[15] as String?,
      studentName: row[16] as String?,
    );
  }

  /// Maps a raw DB row (from `accommodation_fees`) to a [Fee] instance.
  Fee _rowToFee(List<dynamic> row) {
    return Fee(
      id: row[0] as String,
      applicationId: row[1] as String,
      studentId: row[2] as String,
      kind: row[3] as String,
      // DATE/NUMERIC columns can come back as driver-specific types; parse
      // defensively.
      periodMonth: row[4] != null ? DateTime.parse(row[4].toString()) : null,
      amount: double.parse(row[5].toString()),
      currency: row[6] as String,
      status: row[7] as String,
      paidAt: row[8] as DateTime?,
      refundedAt: row[9] as DateTime?,
      createdAt: row[10] as DateTime,
    );
  }
}
