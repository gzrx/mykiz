import 'dart:io';

import 'package:bcrypt/bcrypt.dart';
import 'package:minio_new/minio.dart';
import 'package:postgres/postgres.dart';

/// Seeds the database with demo/test data.
///
/// Creates:
/// - 3 Student accounts (Matric Numbers: A123456, A234567, A345678)
/// - 2 Admin accounts (Staff IDs: S98765, S87654)
/// - 5 announcements authored by seeded Admins
/// - 4 complaints owned by seeded Students with mixed statuses
/// - 3 Blocks (A, B, C) with rooms and beds:
///   - Block A: 3 single + 2 twin_sharing rooms
///   - Block B: 2 single + 3 twin_sharing rooms
///   - Block C: 2 single + 2 twin_sharing rooms
///   (single = 1 bed 'A', twin_sharing = 2 beds 'A'+'B')
///
/// Idempotent: uses INSERT ... ON CONFLICT DO NOTHING so re-running is safe.
Future<void> runSeed(Session connection) async {
  print('🌱 Starting database seed...');

  // Hash password once (bcrypt cost factor 10)
  final salt = BCrypt.gensalt(logRounds: 10);
  final passwordHash = BCrypt.hashpw('password123', salt);

  // Fixed UUIDs for deterministic seeding and idempotency
  const studentIds = [
    '00000000-0000-4000-a000-000000000001',
    '00000000-0000-4000-a000-000000000002',
    '00000000-0000-4000-a000-000000000003',
  ];
  const adminIds = [
    '00000000-0000-4000-a000-000000000004',
    '00000000-0000-4000-a000-000000000005',
  ];
  const announcementIds = [
    '00000000-0000-4000-b000-000000000001',
    '00000000-0000-4000-b000-000000000002',
    '00000000-0000-4000-b000-000000000003',
    '00000000-0000-4000-b000-000000000004',
    '00000000-0000-4000-b000-000000000005',
  ];
  const complaintIds = [
    '00000000-0000-4000-c000-000000000001',
    '00000000-0000-4000-c000-000000000002',
    '00000000-0000-4000-c000-000000000003',
    '00000000-0000-4000-c000-000000000004',
  ];

  // --- Accommodation physical structure IDs ---
  const blockIds = [
    '00000000-0000-4000-d000-000000000001', // Block A
    '00000000-0000-4000-d000-000000000002', // Block B
    '00000000-0000-4000-d000-000000000003', // Block C
  ];

  // Rooms: Block A (A-101..A-105), Block B (B-101..B-105), Block C (C-101..C-104)
  const roomIds = [
    // Block A rooms
    '00000000-0000-4000-d100-000000000001', // A-101 single
    '00000000-0000-4000-d100-000000000002', // A-102 single
    '00000000-0000-4000-d100-000000000003', // A-103 single
    '00000000-0000-4000-d100-000000000004', // A-104 twin_sharing
    '00000000-0000-4000-d100-000000000005', // A-105 twin_sharing
    // Block B rooms
    '00000000-0000-4000-d100-000000000006', // B-101 single
    '00000000-0000-4000-d100-000000000007', // B-102 single
    '00000000-0000-4000-d100-000000000008', // B-103 twin_sharing
    '00000000-0000-4000-d100-000000000009', // B-104 twin_sharing
    '00000000-0000-4000-d100-00000000000a', // B-105 twin_sharing
    // Block C rooms
    '00000000-0000-4000-d100-00000000000b', // C-101 single
    '00000000-0000-4000-d100-00000000000c', // C-102 single
    '00000000-0000-4000-d100-00000000000d', // C-103 twin_sharing
    '00000000-0000-4000-d100-00000000000e', // C-104 twin_sharing
  ];

  // Beds: 1 per single room, 2 per twin_sharing room
  const bedIds = [
    // Block A single rooms (1 bed each)
    '00000000-0000-4000-d200-000000000001', // A-101 bed A
    '00000000-0000-4000-d200-000000000002', // A-102 bed A
    '00000000-0000-4000-d200-000000000003', // A-103 bed A
    // Block A twin_sharing rooms (2 beds each)
    '00000000-0000-4000-d200-000000000004', // A-104 bed A
    '00000000-0000-4000-d200-000000000005', // A-104 bed B
    '00000000-0000-4000-d200-000000000006', // A-105 bed A
    '00000000-0000-4000-d200-000000000007', // A-105 bed B
    // Block B single rooms (1 bed each)
    '00000000-0000-4000-d200-000000000008', // B-101 bed A
    '00000000-0000-4000-d200-000000000009', // B-102 bed A
    // Block B twin_sharing rooms (2 beds each)
    '00000000-0000-4000-d200-00000000000a', // B-103 bed A
    '00000000-0000-4000-d200-00000000000b', // B-103 bed B
    '00000000-0000-4000-d200-00000000000c', // B-104 bed A
    '00000000-0000-4000-d200-00000000000d', // B-104 bed B
    '00000000-0000-4000-d200-00000000000e', // B-105 bed A
    '00000000-0000-4000-d200-00000000000f', // B-105 bed B
    // Block C single rooms (1 bed each)
    '00000000-0000-4000-d200-000000000010', // C-101 bed A
    '00000000-0000-4000-d200-000000000011', // C-102 bed A
    // Block C twin_sharing rooms (2 beds each)
    '00000000-0000-4000-d200-000000000012', // C-103 bed A
    '00000000-0000-4000-d200-000000000013', // C-103 bed B
    '00000000-0000-4000-d200-000000000014', // C-104 bed A
    '00000000-0000-4000-d200-000000000015', // C-104 bed B
  ];

  // --- Seed Students ---
  print('  Creating student accounts...');
  await connection.execute(
    Sql.named(
      'INSERT INTO users (id, identifier, password_hash, role, name) VALUES '
      "(@id1, @ident1, @hash, 'student', @name1), "
      "(@id2, @ident2, @hash, 'student', @name2), "
      "(@id3, @ident3, @hash, 'student', @name3) "
      'ON CONFLICT (identifier) DO NOTHING',
    ),
    parameters: {
      'id1': studentIds[0],
      'ident1': 'A123456',
      'name1': 'Ahmad',
      'id2': studentIds[1],
      'ident2': 'A234567',
      'name2': 'Siti',
      'id3': studentIds[2],
      'ident3': 'A345678',
      'name3': 'Farah',
      'hash': passwordHash,
    },
  );

  // --- Seed Student Profiles (1:1 with seeded students) ---
  // Realistic UKM mock data so demo profiles look complete. Photos are baked
  // repo assets (assets/students/) uploaded to object storage further below;
  // photo_key mirrors the deterministic key set there.
  // Coverage spread on purpose: a local undergrad (NRIC), a senior local
  // undergrad (NRIC), and an international postgrad (passport).
  print('  Creating student profiles...');
  final studentProfiles = <Map<String, dynamic>>[
    {
      'user_id': studentIds[0], // Ahmad
      'email': 'a123456@siswa.ukm.edu.my',
      'phone': '+60 12-345 6789',
      'nationality': 'Malaysian',
      'id_document': '030415-14-5523',
      'id_document_type': 'nric',
      'programme': 'Computer Science',
      'faculty': 'Faculty of Information Science and Technology',
      'study_level': 'undergraduate',
      'study_year': 2,
      'study_semester': 1,
      'photo_key': 'profiles/seed_A123456.jpg',
    },
    {
      'user_id': studentIds[1], // Siti
      'email': 'a234567@siswa.ukm.edu.my',
      'phone': '+60 13-876 5432',
      'nationality': 'Malaysian',
      'id_document': '011128-10-6644',
      'id_document_type': 'nric',
      'programme': 'Business Administration',
      'faculty': 'Faculty of Economics and Management',
      'study_level': 'undergraduate',
      'study_year': 3,
      'study_semester': 2,
      'photo_key': 'profiles/seed_A234567.jpg',
    },
    {
      'user_id': studentIds[2], // Farah
      'email': 'a345678@siswa.ukm.edu.my',
      'phone': '+62 812 3456 7890',
      'nationality': 'Indonesian',
      'id_document': 'C4821975',
      'id_document_type': 'passport',
      'programme': 'Biology',
      'faculty': 'Faculty of Science and Technology',
      'study_level': 'postgraduate',
      'study_year': 1,
      'study_semester': 1,
      'photo_key': 'profiles/seed_A345678.jpg',
    },
  ];
  for (final sp in studentProfiles) {
    await connection.execute(
      Sql.named(
        'INSERT INTO student_profiles (user_id, email, phone, nationality, '
        'id_document, id_document_type, programme, faculty, study_level, '
        'study_year, study_semester, photo_key) VALUES '
        '(@user_id, @email, @phone, @nationality, @id_document, '
        '@id_document_type, @programme, @faculty, @study_level, @study_year, '
        '@study_semester, @photo_key) '
        'ON CONFLICT (user_id) DO UPDATE SET '
        'email = EXCLUDED.email, phone = EXCLUDED.phone, '
        'nationality = EXCLUDED.nationality, '
        'id_document = EXCLUDED.id_document, '
        'id_document_type = EXCLUDED.id_document_type, '
        'programme = EXCLUDED.programme, faculty = EXCLUDED.faculty, '
        'study_level = EXCLUDED.study_level, study_year = EXCLUDED.study_year, '
        'study_semester = EXCLUDED.study_semester, '
        'photo_key = EXCLUDED.photo_key, updated_at = NOW()',
      ),
      parameters: sp,
    );
  }

  // --- Seed Admins ---
  print('  Creating admin accounts...');
  await connection.execute(
    Sql.named(
      'INSERT INTO users (id, identifier, password_hash, role, name) VALUES '
      "(@id1, @ident1, @hash, 'admin', @name1), "
      "(@id2, @ident2, @hash, 'admin', @name2) "
      'ON CONFLICT (identifier) DO NOTHING',
    ),
    parameters: {
      'id1': adminIds[0],
      'ident1': 'S98765',
      'name1': 'Dr. Aminah',
      'id2': adminIds[1],
      'ident2': 'S87654',
      'name2': 'Encik Razak',
      'hash': passwordHash,
    },
  );

  // --- Seed Announcements ---
  print('  Creating announcements...');
  final announcements = [
    {
      'id': announcementIds[0],
      'title': 'Welcome to KIZ Semester 2 2024/2025',
      'body': 'Welcome all residents to the new semester. Please ensure your '
          'room registration is complete by the end of this week.',
      'author_id': adminIds[0],
    },
    {
      'id': announcementIds[1],
      'title': 'Water Supply Interruption Notice',
      'body': 'There will be a scheduled water supply interruption on 15 March '
          '2025 from 9:00 AM to 5:00 PM for maintenance work. Please store '
          'sufficient water beforehand.',
      'author_id': adminIds[0],
    },
    {
      'id': announcementIds[2],
      'title': 'KIZ Sports Day Registration Open',
      'body': 'Registration for the annual KIZ Sports Day is now open. Events '
          'include badminton, futsal, and volleyball. Sign up at the office '
          'before 20 March 2025.',
      'author_id': adminIds[1],
    },
    {
      'id': announcementIds[3],
      'title': 'WiFi Upgrade Scheduled',
      'body': 'The campus WiFi infrastructure will be upgraded next week. '
          'Expect intermittent connectivity on Monday and Tuesday. The new '
          'system will provide faster speeds across all blocks.',
      'author_id': adminIds[1],
    },
    {
      'id': announcementIds[4],
      'title': 'Quiet Hours Reminder',
      'body':
          'Please be reminded that quiet hours are from 11:00 PM to 7:00 AM '
              'daily. Residents are expected to keep noise levels low during '
              'these hours to ensure a conducive study environment.',
      'author_id': adminIds[0],
    },
  ];

  for (final ann in announcements) {
    await connection.execute(
      Sql.named(
        'INSERT INTO announcements (id, title, body, author_id) VALUES '
        '(@id, @title, @body, @author_id) '
        'ON CONFLICT (id) DO NOTHING',
      ),
      parameters: ann,
    );
  }
  await _seedAnnouncementImages(connection, announcements);

  // --- Seed Complaints ---
  print('  Creating complaints...');
  final complaints = [
    {
      'id': complaintIds[0],
      'student_id': studentIds[0],
      'description': 'The ceiling fan in room B-204 is making loud '
          'rattling noises and vibrates excessively when turned on.',
      'location': 'Block B, Room 204',
      'status': 'submitted',
    },
    {
      'id': complaintIds[1],
      'student_id': studentIds[1],
      'description': 'Water is leaking from the bathroom pipe under the '
          'sink. The floor gets wet and slippery.',
      'location': 'Block A, Room 112, Bathroom',
      'status': 'in_progress',
    },
    {
      'id': complaintIds[2],
      'student_id': studentIds[2],
      'description': 'The corridor light on the third floor has been '
          'flickering for two weeks and sometimes goes off completely.',
      'location': 'Block C, Level 3 Corridor',
      'status': 'resolved',
    },
    {
      'id': complaintIds[3],
      'student_id': studentIds[0],
      'description': 'The washing machine number 3 in the laundry room '
          'does not spin properly. Clothes come out still soaking wet.',
      'location': 'Laundry Room, Ground Floor',
      'status': 'submitted',
    },
  ];

  for (final complaint in complaints) {
    await connection.execute(
      Sql.named(
        'INSERT INTO complaints (id, student_id, description, location, status) '
        'VALUES (@id, @student_id, @description, @location, @status) '
        'ON CONFLICT (id) DO NOTHING',
      ),
      parameters: complaint,
    );
  }
  await _seedComplaintImages(connection, complaints);

  // --- Seed Blocks ---
  print('  Creating accommodation blocks...');
  await connection.execute(
    Sql.named(
      'INSERT INTO blocks (id, name) VALUES '
      "(@id1, 'Block A'), "
      "(@id2, 'Block B'), "
      "(@id3, 'Block C') "
      'ON CONFLICT (id) DO NOTHING',
    ),
    parameters: {
      'id1': blockIds[0],
      'id2': blockIds[1],
      'id3': blockIds[2],
    },
  );

  // --- Seed Rooms ---
  print('  Creating rooms...');
  // Room data: [id, block_id, room_number, room_type]
  final rooms = [
    // Block A: 3 single + 2 twin_sharing
    [roomIds[0], blockIds[0], 'A-101', 'single'],
    [roomIds[1], blockIds[0], 'A-102', 'single'],
    [roomIds[2], blockIds[0], 'A-103', 'single'],
    [roomIds[3], blockIds[0], 'A-104', 'twin_sharing'],
    [roomIds[4], blockIds[0], 'A-105', 'twin_sharing'],
    // Block B: 2 single + 3 twin_sharing
    [roomIds[5], blockIds[1], 'B-101', 'single'],
    [roomIds[6], blockIds[1], 'B-102', 'single'],
    [roomIds[7], blockIds[1], 'B-103', 'twin_sharing'],
    [roomIds[8], blockIds[1], 'B-104', 'twin_sharing'],
    [roomIds[9], blockIds[1], 'B-105', 'twin_sharing'],
    // Block C: 2 single + 2 twin_sharing
    [roomIds[10], blockIds[2], 'C-101', 'single'],
    [roomIds[11], blockIds[2], 'C-102', 'single'],
    [roomIds[12], blockIds[2], 'C-103', 'twin_sharing'],
    [roomIds[13], blockIds[2], 'C-104', 'twin_sharing'],
  ];

  for (final room in rooms) {
    await connection.execute(
      Sql.named(
        'INSERT INTO rooms (id, block_id, room_number, room_type) '
        'VALUES (@id, @block_id, @room_number, @room_type) '
        'ON CONFLICT (id) DO NOTHING',
      ),
      parameters: {
        'id': room[0],
        'block_id': room[1],
        'room_number': room[2],
        'room_type': room[3],
      },
    );
  }

  // --- Seed Beds ---
  // Invariant: single rooms get 1 bed (label 'A'),
  //            twin_sharing rooms get 2 beds (labels 'A' and 'B')
  print('  Creating beds...');
  final beds = [
    // Block A single rooms — 1 bed each
    [bedIds[0], roomIds[0], 'A'],
    [bedIds[1], roomIds[1], 'A'],
    [bedIds[2], roomIds[2], 'A'],
    // Block A twin_sharing rooms — 2 beds each
    [bedIds[3], roomIds[3], 'A'],
    [bedIds[4], roomIds[3], 'B'],
    [bedIds[5], roomIds[4], 'A'],
    [bedIds[6], roomIds[4], 'B'],
    // Block B single rooms — 1 bed each
    [bedIds[7], roomIds[5], 'A'],
    [bedIds[8], roomIds[6], 'A'],
    // Block B twin_sharing rooms — 2 beds each
    [bedIds[9], roomIds[7], 'A'],
    [bedIds[10], roomIds[7], 'B'],
    [bedIds[11], roomIds[8], 'A'],
    [bedIds[12], roomIds[8], 'B'],
    [bedIds[13], roomIds[9], 'A'],
    [bedIds[14], roomIds[9], 'B'],
    // Block C single rooms — 1 bed each
    [bedIds[15], roomIds[10], 'A'],
    [bedIds[16], roomIds[11], 'A'],
    // Block C twin_sharing rooms — 2 beds each
    [bedIds[17], roomIds[12], 'A'],
    [bedIds[18], roomIds[12], 'B'],
    [bedIds[19], roomIds[13], 'A'],
    [bedIds[20], roomIds[13], 'B'],
  ];

  for (final bed in beds) {
    await connection.execute(
      Sql.named(
        'INSERT INTO beds (id, room_id, bed_label) '
        'VALUES (@id, @room_id, @bed_label) '
        'ON CONFLICT (id) DO NOTHING',
      ),
      parameters: {
        'id': bed[0],
        'room_id': bed[1],
        'bed_label': bed[2],
      },
    );
  }

  // --- Seed Facilities ---
  print('  Creating facilities...');
  const facilityIds = [
    '00000000-0000-4000-e000-000000000001', // Badminton (auto)
    '00000000-0000-4000-e000-000000000002', // Futsal (manual)
    '00000000-0000-4000-e000-000000000003', // Study Room (auto)
  ];
  await connection.execute(
    Sql.named(
      'INSERT INTO facilities (id, name, description, approval_mode, capacity) VALUES '
      "(@id1, 'Badminton Court', 'Indoor court', 'auto', 4), "
      "(@id2, 'Futsal Court', 'Outdoor futsal', 'manual', 10), "
      "(@id3, 'Study Room', 'Quiet study room', 'auto', 6) "
      'ON CONFLICT (id) DO NOTHING',
    ),
    parameters: {
      'id1': facilityIds[0],
      'id2': facilityIds[1],
      'id3': facilityIds[2],
    },
  );

  // --- Seed Slot Configs (2 per facility, non-overlapping) ---
  print('  Creating facility slot configs...');
  const slotIds = [
    '00000000-0000-4000-e100-000000000001',
    '00000000-0000-4000-e100-000000000002',
    '00000000-0000-4000-e100-000000000003',
    '00000000-0000-4000-e100-000000000004',
    '00000000-0000-4000-e100-000000000005',
    '00000000-0000-4000-e100-000000000006',
  ];
  final slots = [
    [slotIds[0], facilityIds[0], '08:00', '10:00'],
    [slotIds[1], facilityIds[0], '10:00', '12:00'],
    [slotIds[2], facilityIds[1], '16:00', '18:00'],
    [slotIds[3], facilityIds[1], '18:00', '20:00'],
    [slotIds[4], facilityIds[2], '09:00', '11:00'],
    [slotIds[5], facilityIds[2], '14:00', '16:00'],
  ];
  for (final s in slots) {
    await connection.execute(
      Sql.named(
        'INSERT INTO facility_slot_configs (id, facility_id, start_time, end_time) '
        'VALUES (@id, @fid, @st::time, @et::time) ON CONFLICT (id) DO NOTHING',
      ),
      parameters: {'id': s[0], 'fid': s[1], 'st': s[2], 'et': s[3]},
    );
  }

  // --- Seed Bookings (mixed statuses across facilities/dates) ---
  print('  Creating bookings...');
  const bookingIds = [
    '00000000-0000-4000-e200-000000000001',
    '00000000-0000-4000-e200-000000000002',
    '00000000-0000-4000-e200-000000000003',
    '00000000-0000-4000-e200-000000000004',
    '00000000-0000-4000-e200-000000000005',
  ];
  // [id, ref, student, facility, slot, dateOffsetDays, status]
  final bookings = [
    [
      bookingIds[0],
      'BK-SEED-0001',
      studentIds[0],
      facilityIds[0],
      slotIds[0],
      2,
      'confirmed'
    ],
    [
      bookingIds[1],
      'BK-SEED-0002',
      studentIds[1],
      facilityIds[1],
      slotIds[2],
      1,
      'pending'
    ],
    [
      bookingIds[2],
      'BK-SEED-0003',
      studentIds[2],
      facilityIds[2],
      slotIds[4],
      -3,
      'completed'
    ],
    [
      bookingIds[3],
      'BK-SEED-0004',
      studentIds[0],
      facilityIds[1],
      slotIds[3],
      -1,
      'no_show'
    ],
    [
      bookingIds[4],
      'BK-SEED-0005',
      studentIds[1],
      facilityIds[2],
      slotIds[5],
      -5,
      'cancelled'
    ],
  ];
  for (final b in bookings) {
    await connection.execute(
      Sql.named(
        'INSERT INTO bookings '
        '(id, booking_reference, student_id, facility_id, slot_config_id, booking_date, status) '
        'VALUES (@id, @ref, @sid, @fid, @slot, CURRENT_DATE + @off::int, @status) '
        'ON CONFLICT (id) DO NOTHING',
      ),
      parameters: {
        'id': b[0],
        'ref': b[1],
        'sid': b[2],
        'fid': b[3],
        'slot': b[4],
        'off': b[5],
        'status': b[6],
      },
    );
  }

  // --- Seed Accommodation Applications (mixed statuses) ---
  // status enum: submitted | approved | checked_in | checked_out | rejected
  print('  Creating accommodation applications...');
  const appIds = [
    '00000000-0000-4000-e300-000000000001',
    '00000000-0000-4000-e300-000000000002',
    '00000000-0000-4000-e300-000000000003',
  ];
  // Application 1: submitted (single, no assignment yet)
  await connection.execute(
    Sql.named(
      'INSERT INTO accommodation_applications '
      '(id, student_id, status, room_type, tenancy_start, tenancy_end) '
      "VALUES (@id, @sid, 'submitted', 'single', "
      "CURRENT_DATE, CURRENT_DATE + INTERVAL '1 month') "
      'ON CONFLICT (id) DO NOTHING',
    ),
    parameters: {'id': appIds[0], 'sid': studentIds[0]},
  );
  // Application 2: approved with bed assignment (bed A-101 -> bedIds[0])
  await connection.execute(
    Sql.named(
      'INSERT INTO accommodation_applications '
      '(id, student_id, status, room_type, '
      ' assigned_block_id, assigned_room_id, assigned_bed_id, '
      ' tenancy_start, tenancy_end) '
      "VALUES (@id, @sid, 'approved', 'single', @block, @room, @bed, "
      "CURRENT_DATE, CURRENT_DATE + INTERVAL '1 month') "
      // Upsert the assignment so a re-seed over a stale row keeps the bed link
      // in sync with the is_occupied flag set below (avoids orphaned occupied
      // beds that show "1/1 filled" with no occupant).
      'ON CONFLICT (id) DO UPDATE SET '
      "status = 'approved', "
      'assigned_block_id = EXCLUDED.assigned_block_id, '
      'assigned_room_id = EXCLUDED.assigned_room_id, '
      'assigned_bed_id = EXCLUDED.assigned_bed_id',
    ),
    parameters: {
      'id': appIds[1],
      'sid': studentIds[1],
      'block': blockIds[0],
      'room': roomIds[0],
      'bed': bedIds[0],
    },
  );
  // Mark that bed occupied so occupancy shows 1/1 for A-101
  await connection.execute(
    Sql.named('UPDATE beds SET is_occupied = TRUE WHERE id = @bed'),
    parameters: {'bed': bedIds[0]},
  );
  // Application 3: rejected (twin_sharing)
  await connection.execute(
    Sql.named(
      'INSERT INTO accommodation_applications '
      '(id, student_id, status, room_type, tenancy_start, tenancy_end, '
      ' rejection_reason) '
      "VALUES (@id, @sid, 'rejected', 'twin_sharing', "
      "CURRENT_DATE, CURRENT_DATE + INTERVAL '1 month', @reason) "
      'ON CONFLICT (id) DO NOTHING',
    ),
    parameters: {
      'id': appIds[2],
      'sid': studentIds[2],
      'reason': 'No twin-sharing beds available for the requested period.',
    },
  );

  // --- Directory places (idempotent, fixed UUIDs) ---
  // Baked from the production DB: field values (incl. admin coordinate/name
  // edits made via the app) and gallery images. Images ship as repo assets
  // under packages/backend/assets/places/ and are uploaded to object storage
  // below, so a fresh MinIO volume is fully reproducible from seed alone.
  //
  // Per place, `images` is the number of gallery files present as
  // assets/places/seed_<NN>_<pos>.jpg (NN = last 2 digits of the id). The
  // cover is always the pos-0 image (matching production).
  const places = <Map<String, dynamic>>[
    {
      'id': '00000000-0000-4000-e000-000000000001',
      'name': 'Perpustakaan Tun Sri Lanang (PTSL)',
      'category': 'library',
      'short': "UKM's main library.",
      'full': 'The central library of UKM, offering study spaces, reference '
          'collections, computers, printing and WiFi for all students.',
      'amenities': ['WiFi', 'Study rooms', 'Computers', 'Printing'],
      'hours': 'Mon–Fri 8:30am–9:00pm',
      'lat': 2.9255821737676277,
      'lng': 101.78170120392983,
      'position': 0,
      'images': 2,
    },
    {
      'id': '00000000-0000-4000-e000-000000000002',
      'name': 'PUSANIKA (Pusat Sukan & Aktiviti)',
      'category': 'services',
      'short': 'Student centre & activity hub.',
      'full': 'The student activity centre hosting societies, event halls, '
          'the student affairs office and common gathering spaces.',
      'amenities': ['Event halls', 'Student offices', 'WiFi'],
      'hours': 'Daily 8:00am–10:00pm',
      'lat': 2.9288,
      'lng': 101.7792,
      'position': 0,
      'images': 2,
    },
    {
      'id': '00000000-0000-4000-e000-000000000003',
      'name': 'Stesen KTM Komuter UKM',
      'category': 'transport',
      'short': 'Nearest KTM Komuter station.',
      'full': 'The UKM Komuter station on the KTM line, the closest rail link '
          'to campus for trips toward KL Sentral and Seremban.',
      'amenities': ['Ticketing', 'Parking', 'Feeder bus'],
      'hours': 'Daily 6:00am–11:30pm',
      'lat': 2.939669059026041,
      'lng': 101.7878744263073,
      'position': 0,
      'images': 3,
    },
    {
      'id': '00000000-0000-4000-e000-000000000004',
      'name': 'Stesen MRT / KTM Kajang',
      'category': 'transport',
      'short': 'MRT Kajang terminus & KTM interchange.',
      'full': 'Kajang station, southern terminus of the MRT Kajang Line and a '
          'KTM Komuter interchange — the main gateway into the MRT network.',
      'amenities': ['MRT', 'KTM', 'Parking', 'Taxi/e-hailing'],
      'hours': 'Daily 6:00am–12:00am',
      'lat': 2.98413806499931,
      'lng': 101.79040409123903,
      'position': 0,
      'images': 2,
    },
    {
      'id': '00000000-0000-4000-e000-000000000005',
      'name': 'Pusat Kesihatan Universiti (PKU)',
      'category': 'health',
      'short': 'On-campus health clinic.',
      'full': 'The university health centre providing outpatient care, basic '
          'treatment and referrals for students and staff.',
      'amenities': ['Clinic', 'Pharmacy', 'Wheelchair access'],
      'hours': 'Mon–Fri 8:00am–5:00pm',
      'lat': 2.9305,
      'lng': 101.7783,
      'position': 0,
      'images': 1,
    },
    {
      'id': '00000000-0000-4000-e000-000000000006',
      'name': 'Masjid UKM',
      'category': 'prayer',
      'short': 'Main campus mosque.',
      'full': 'The central mosque of UKM for the five daily prayers, Friday '
          'prayers and religious programmes.',
      'amenities': ['Prayer hall', 'Ablution area', 'Wheelchair access'],
      'hours': 'Open daily for all prayers',
      'lat': 2.929190375502646,
      'lng': 101.77710681870862,
      'position': 0,
      'images': 1,
    },
    {
      'id': '00000000-0000-4000-e000-000000000007',
      'name': 'Dewan Canselor Tun Abdul Razak (DECTAR)',
      'category': 'services',
      'short': 'Main ceremonial hall.',
      'full': 'The grand hall used for convocations, major events and large '
          'university ceremonies.',
      'amenities': ['Auditorium', 'Event space'],
      'hours': 'Event-dependent',
      'lat': 2.9304297686600056,
      'lng': 101.77842465795767,
      'position': 0,
      'images': 2,
    },
    {
      'id': '00000000-0000-4000-e000-000000000008',
      'name': 'Alamanda Shopping Centre, Putrajaya',
      'category': 'shopping',
      'short': 'Nearby mall in Putrajaya.',
      'full': 'A large shopping centre in Putrajaya with supermarkets, '
          'restaurants, a cinema and everyday retail — a popular weekend spot.',
      'amenities': ['Supermarket', 'Food court', 'Cinema', 'ATMs'],
      'hours': 'Daily 10:00am–10:00pm',
      'lat': 2.9398,
      'lng': 101.7122,
      'position': 0,
      'images': 2,
    },
    {
      'id': '00000000-0000-4000-e000-000000000009',
      'name': 'Pusat Sukan UKM (Sports Complex)',
      'category': 'recreation',
      'short': 'Campus sports complex & stadium.',
      'full': 'Sports facilities including fields, courts, a track and a '
          'stadium for student recreation and events.',
      'amenities': ['Field', 'Courts', 'Track', 'Gym'],
      'hours': 'Daily 7:00am–10:00pm',
      'lat': 2.932242666979358,
      'lng': 101.78464032394794,
      'position': 0,
      'images': 1,
    },
    {
      'id': '00000000-0000-4000-e000-000000000010',
      'name': 'Bangunan Canselori UKM (Administration & Banks)',
      'category': 'services',
      'short': 'Admin office & ATM cluster.',
      'full': 'The main administration building where student services, the '
          'bursary and on-campus bank ATMs are located.',
      'amenities': ['ATMs', 'Student services', 'Bursary'],
      'hours': 'Mon–Fri 8:00am–5:00pm',
      'lat': 2.928993535000934,
      'lng': 101.7800190818802,
      'position': 0,
      'images': 1,
    },
    {
      'id': '00000000-0000-4000-e000-000000000011',
      'name': 'Kompleks Tun Seri Lanang Food Court',
      'category': 'dining',
      'short': 'Central campus food court.',
      'full': 'A busy food court offering a range of affordable local and '
          'halal meals close to the library and lecture halls.',
      'amenities': ['Halal food', 'Seating', 'Cashless payment'],
      'hours': 'Daily 7:30am–9:00pm',
      'lat': 2.9257203485042855,
      'lng': 101.78173999006627,
      'position': 0,
      'images': 2,
    },
    {
      'id': '00000000-0000-4000-e000-000000000012',
      'name': 'Fakulti Sains dan Teknologi (FST)',
      'category': 'services',
      'short': 'Science & Technology faculty.',
      'full': 'One of the main faculty complexes, with lecture halls, labs and '
          'departmental offices for science and technology programmes.',
      'amenities': ['Lecture halls', 'Labs', 'WiFi'],
      'hours': 'Mon–Fri 8:00am–6:00pm',
      'lat': 2.9237236057393465,
      'lng': 101.78166033034815,
      'position': 0,
      'images': 2,
    },
    {
      'id': '00000000-0000-4000-e000-000000000013',
      'name': 'Bangi Gateway',
      'category': 'shopping',
      'short': 'Shopping & dining in Bangi.',
      'full': 'A shopping and lifestyle mall in nearby Bangi with groceries, '
          'eateries and services within a short ride of campus.',
      'amenities': ['Supermarket', 'Restaurants', 'ATMs'],
      'hours': 'Daily 10:00am–10:00pm',
      'lat': 2.933054544726054,
      'lng': 101.76538193244208,
      'position': 0,
      'images': 2,
    },
    {
      'id': '00000000-0000-4000-e000-000000000014',
      'name': 'Hospital Canselor Tuanku Muhriz (HCTM/PPUKM)',
      'category': 'health',
      'short': "UKM's teaching hospital (Cheras).",
      'full': 'The UKM Medical Centre teaching hospital in Cheras, offering '
          'full specialist and emergency medical services.',
      'amenities': ['Emergency', 'Specialists', 'Pharmacy', 'Parking'],
      'hours': 'Emergency 24 hours',
      'lat': 3.0983,
      'lng': 101.7261,
      'position': 0,
      'images': 1,
    },
    {
      'id': '00000000-0000-4000-e000-000000000015',
      'name': 'Kolej Keris Mas Convenience Store',
      'category': 'shopping',
      'short': 'Nearest campus convenience store.',
      'full': 'An on-campus convenience store for daily essentials, snacks and '
          'top-ups, close to the residential colleges.',
      'amenities': ['Groceries', 'Top-ups', 'Cashless payment'],
      'hours': 'Daily 8:00am–11:00pm',
      'lat': 2.9268368691861477,
      'lng': 101.78926817631306,
      'position': 0,
      'images': 2,
    },
  ];

  for (final p in places) {
    final imageCount = p['images'] as int;
    final nn = (p['id'] as String).substring((p['id'] as String).length - 2);
    // Cover is the pos-0 image (null when a place has no images).
    final coverKey = imageCount > 0 ? 'places/seed_${nn}_0.jpg' : null;
    await connection.execute(
      Sql.named(
        'INSERT INTO places (id, name, category, short_description, '
        'full_description, amenities, opening_hours, latitude, longitude, '
        'cover_object_key, position) '
        'VALUES (@id, @name, @category, @short, @full, @amenities, @hours, '
        '@lat, @lng, @cover, @position) ON CONFLICT (id) DO NOTHING',
      ),
      parameters: {
        'id': p['id'],
        'name': p['name'],
        'category': p['category'],
        'short': p['short'],
        'full': p['full'],
        'amenities': p['amenities'],
        'hours': p['hours'],
        'lat': p['lat'],
        'lng': p['lng'],
        'cover': coverKey,
        'position': p['position'],
      },
    );
  }

  // --- Directory place images ---
  // Upload each gallery asset to object storage (deterministic keys, so
  // re-running overwrites the same object) and record it in place_images with
  // a fixed id (ON CONFLICT DO NOTHING keeps re-runs idempotent). Skipped
  // gracefully if MinIO is unreachable so the rest of the seed still succeeds.
  await _seedPlaceImages(connection, places);

  // --- Directory & student images live in object storage; upload the baked
  // student profile photos too (assets/students/). ---
  await _seedStudentPhotos(studentProfiles);

  print('✅ Seed completed successfully!');
  print('   - ${places.length} Directory places');
  print('   - 3 Students (A123456, A234567, A345678)');
  print('   - 2 Admins (S98765, S87654)');
  print('   - 5 Announcements (each with 1 image)');
  print('   - 4 Complaints (2 submitted, 1 in_progress, 1 resolved; each with 1 image)');
  print('   - 3 Blocks (A, B, C) with 14 rooms and 21 beds');
  print('   - 3 Facilities, 6 slot configs, 5 bookings');
  print('   - 3 Accommodation applications (submitted/approved/rejected)');
  print('   Password for all accounts: password123');
}

/// Uploads baked directory gallery images to object storage and records them
/// in `place_images`. Idempotent: object keys and image ids are deterministic,
/// so re-running overwrites the same objects and skips existing rows.
///
/// Image bytes live in the repo at `packages/backend/assets/places/` as
/// `seed_<NN>_<pos>.jpg` (NN = last 2 digits of the place id). If MinIO is
/// unreachable the step is skipped with a warning so the rest of the seed
/// (which is DB-only) still completes.
Future<void> _seedPlaceImages(
  Session connection,
  List<Map<String, dynamic>> places,
) async {
  print('  Uploading directory place images...');

  final storage = await _openSeedBucket('place images');
  if (storage == null) return;
  final (minio, bucket) = storage;

  // Assets sit at ../assets/places relative to bin/seed.dart.
  final assetsDir = Directory.fromUri(
    Platform.script.resolve('../assets/places/'),
  );

  var uploaded = 0;
  for (final p in places) {
    final id = p['id'] as String;
    final nn = id.substring(id.length - 2);
    final imageCount = p['images'] as int;
    for (var pos = 0; pos < imageCount; pos++) {
      final fileName = 'seed_${nn}_$pos.jpg';
      final file = File('${assetsDir.path}/$fileName');
      if (!file.existsSync()) {
        print('  ⚠️  Missing asset $fileName — skipping.');
        continue;
      }
      final bytes = await file.readAsBytes();
      final key = 'places/$fileName';
      await minio.putObject(
        bucket,
        key,
        Stream.value(bytes),
        size: bytes.length,
        metadata: {'Content-Type': 'image/jpeg'},
      );
      // Deterministic image id: e400-000000000<NN><pos> (12 hex digits).
      final imageId = '00000000-0000-4000-e400-000000000$nn$pos';
      await connection.execute(
        Sql.named(
          'INSERT INTO place_images (id, place_id, object_key, position) '
          'VALUES (@id, @pid, @key, @pos) '
          'ON CONFLICT (place_id, position) DO NOTHING',
        ),
        parameters: {'id': imageId, 'pid': id, 'key': key, 'pos': pos},
      );
      uploaded++;
    }
  }
  print('  Uploaded $uploaded place images.');
}

/// Uploads one baked cover image per seeded announcement to object storage and
/// records it in `announcement_images` at position 0. Mirrors [_seedPlaceImages]:
/// object keys and image ids are deterministic (from the last 2 digits NN of the
/// announcement id), so re-running overwrites the same object and skips existing
/// rows. Bytes live in `packages/backend/assets/announcements/` as
/// `seed_<NN>_0.jpg`. Skipped if MinIO is unreachable.
Future<void> _seedAnnouncementImages(
  Session connection,
  List<Map<String, dynamic>> announcements,
) async {
  print('  Uploading announcement images...');

  final storage = await _openSeedBucket('announcement images');
  if (storage == null) return;
  final (minio, bucket) = storage;

  final assetsDir = Directory.fromUri(
    Platform.script.resolve('../assets/announcements/'),
  );

  var uploaded = 0;
  for (final ann in announcements) {
    final id = ann['id'] as String;
    final nn = id.substring(id.length - 2);
    final fileName = 'seed_${nn}_0.jpg';
    final file = File('${assetsDir.path}/$fileName');
    if (!file.existsSync()) {
      print('  ⚠️  Missing asset $fileName — skipping.');
      continue;
    }
    final bytes = await file.readAsBytes();
    final key = 'announcements/$fileName';
    await minio.putObject(
      bucket,
      key,
      Stream.value(bytes),
      size: bytes.length,
      metadata: {'Content-Type': 'image/jpeg'},
    );
    final imageId = '00000000-0000-4000-b100-000000000${nn}0';
    await connection.execute(
      Sql.named(
        'INSERT INTO announcement_images (id, announcement_id, object_key, position) '
        'VALUES (@id, @aid, @key, 0) '
        'ON CONFLICT (announcement_id, position) DO NOTHING',
      ),
      parameters: {'id': imageId, 'aid': id, 'key': key},
    );
    uploaded++;
  }
  print('  Uploaded $uploaded announcement images.');
}

/// Uploads one baked image per seeded complaint to object storage and records it
/// in `complaint_images` at position 0. Same deterministic scheme as
/// [_seedAnnouncementImages]; bytes live in `packages/backend/assets/complaints/`
/// as `seed_<NN>_0.jpg`. Skipped if MinIO is unreachable.
Future<void> _seedComplaintImages(
  Session connection,
  List<Map<String, dynamic>> complaints,
) async {
  print('  Uploading complaint images...');

  final storage = await _openSeedBucket('complaint images');
  if (storage == null) return;
  final (minio, bucket) = storage;

  final assetsDir = Directory.fromUri(
    Platform.script.resolve('../assets/complaints/'),
  );

  var uploaded = 0;
  for (final complaint in complaints) {
    final id = complaint['id'] as String;
    final nn = id.substring(id.length - 2);
    final fileName = 'seed_${nn}_0.jpg';
    final file = File('${assetsDir.path}/$fileName');
    if (!file.existsSync()) {
      print('  ⚠️  Missing asset $fileName — skipping.');
      continue;
    }
    final bytes = await file.readAsBytes();
    final key = 'complaints/$fileName';
    await minio.putObject(
      bucket,
      key,
      Stream.value(bytes),
      size: bytes.length,
      metadata: {'Content-Type': 'image/jpeg'},
    );
    final imageId = '00000000-0000-4000-c100-000000000${nn}0';
    await connection.execute(
      Sql.named(
        'INSERT INTO complaint_images (id, complaint_id, object_key, position) '
        'VALUES (@id, @cid, @key, 0) '
        'ON CONFLICT (complaint_id, position) DO NOTHING',
      ),
      parameters: {'id': imageId, 'cid': id, 'key': key},
    );
    uploaded++;
  }
  print('  Uploaded $uploaded complaint images.');
}

/// Opens (creating if needed) the shared uploads bucket for seeding. Returns
/// `null` — logging a warning tagged with [what] — when object storage is
/// unreachable, so image steps degrade gracefully without failing the seed.
Future<(Minio, String)?> _openSeedBucket(String what) async {
  final minio = Minio(
    endPoint: Platform.environment['MINIO_ENDPOINT'] ?? 'localhost',
    port: int.parse(Platform.environment['MINIO_PORT'] ?? '9000'),
    useSSL: false,
    accessKey: Platform.environment['MINIO_ACCESS_KEY'] ?? 'mykiz_minio',
    secretKey:
        Platform.environment['MINIO_SECRET_KEY'] ?? 'mykiz_minio_secret',
  );
  final bucket = Platform.environment['MINIO_BUCKET'] ?? 'mykiz-uploads';
  try {
    if (!await minio.bucketExists(bucket)) {
      await minio.makeBucket(bucket);
    }
  } catch (e) {
    print('  ⚠️  Skipping $what — object storage unavailable: $e');
    return null;
  }
  return (minio, bucket);
}

/// Uploads baked student profile photos to object storage under their
/// deterministic `photo_key` (already stored on each profile row). Bytes live
/// in `packages/backend/assets/students/` as `seed_<MATRIC>.jpg`. Idempotent:
/// same key overwrites the same object. Skipped if MinIO is unreachable.
Future<void> _seedStudentPhotos(
  List<Map<String, dynamic>> profiles,
) async {
  print('  Uploading student profile photos...');

  final storage = await _openSeedBucket('student photos');
  if (storage == null) return;
  final (minio, bucket) = storage;

  final assetsDir = Directory.fromUri(
    Platform.script.resolve('../assets/students/'),
  );

  var uploaded = 0;
  for (final sp in profiles) {
    final key = sp['photo_key'] as String?;
    if (key == null) continue;
    // key is 'profiles/seed_<MATRIC>.jpg'; the asset shares the file name.
    final fileName = key.split('/').last;
    final file = File('${assetsDir.path}/$fileName');
    if (!file.existsSync()) {
      print('  ⚠️  Missing asset $fileName — skipping.');
      continue;
    }
    final bytes = await file.readAsBytes();
    await minio.putObject(
      bucket,
      key,
      Stream.value(bytes),
      size: bytes.length,
      metadata: {'Content-Type': 'image/jpeg'},
    );
    uploaded++;
  }
  print('  Uploaded $uploaded student photos.');
}
