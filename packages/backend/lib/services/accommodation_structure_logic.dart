/// Pure helpers for accommodation structure management.
/// No database access — safe to unit-test in isolation.

/// Bed labels that a room of [roomType] must have when fully provisioned.
List<String> bedLabelsForRoomType(String roomType) {
  switch (roomType) {
    case 'single':
      return ['A'];
    case 'twin_sharing':
      return ['A', 'B'];
    default:
      throw ArgumentError('Unknown room type: $roomType');
  }
}

/// The set of bed operations needed to bring a room's beds in line with
/// [newRoomType], given which labels currently exist active vs inactive.
class BedReconciliation {
  const BedReconciliation({
    required this.toCreate,
    required this.toActivate,
    required this.toDeactivate,
  });

  final Set<String> toCreate;
  final Set<String> toActivate;
  final Set<String> toDeactivate;
}

BedReconciliation reconcileBeds({
  required String newRoomType,
  required Set<String> activeLabels,
  required Set<String> inactiveLabels,
}) {
  final wanted = bedLabelsForRoomType(newRoomType).toSet();

  final toCreate = <String>{};
  final toActivate = <String>{};
  for (final label in wanted) {
    if (activeLabels.contains(label)) continue;
    if (inactiveLabels.contains(label)) {
      toActivate.add(label);
    } else {
      toCreate.add(label);
    }
  }

  final toDeactivate = activeLabels.difference(wanted);

  return BedReconciliation(
    toCreate: toCreate,
    toActivate: toActivate,
    toDeactivate: toDeactivate,
  );
}

/// One flattened DB row from the occupancy query: a room joined to at most one
/// bed and, if that bed is held by an approved/checked_in application, the
/// occupying student. A room with no beds appears as a single row with a null
/// [bedId].
class OccupancyRow {
  const OccupancyRow({
    required this.roomId,
    required this.roomNumber,
    required this.roomType,
    this.bedId,
    this.bedOccupied = false,
    this.occupantStudentId,
    this.occupantName,
    this.occupantBedLabel,
  });

  final String roomId;
  final String roomNumber;
  final String roomType;
  final String? bedId;
  final bool bedOccupied;
  final String? occupantStudentId;
  final String? occupantName;
  final String? occupantBedLabel;
}

/// Groups flat occupancy rows into one entry per room with bed counts and the
/// list of occupants. Preserves first-seen room order. No database access.
///
/// Each output map: `{roomId, roomNumber, roomType, total, occupied,
/// occupants: [{studentId, name, bedLabel}]}`.
List<Map<String, dynamic>> aggregateOccupancy(List<OccupancyRow> rows) {
  final order = <String>[];
  final byRoom = <String, Map<String, dynamic>>{};

  for (final row in rows) {
    final room = byRoom.putIfAbsent(row.roomId, () {
      order.add(row.roomId);
      return <String, dynamic>{
        'roomId': row.roomId,
        'roomNumber': row.roomNumber,
        'roomType': row.roomType,
        'total': 0,
        'occupied': 0,
        'occupants': <Map<String, dynamic>>[],
      };
    });

    if (row.bedId != null) {
      room['total'] = (room['total'] as int) + 1;
      if (row.bedOccupied) room['occupied'] = (room['occupied'] as int) + 1;
    }
    if (row.occupantStudentId != null) {
      (room['occupants'] as List<Map<String, dynamic>>).add({
        'studentId': row.occupantStudentId,
        'name': row.occupantName ?? '',
        'bedLabel': row.occupantBedLabel ?? '',
      });
    }
  }

  return [for (final id in order) byRoom[id]!];
}
