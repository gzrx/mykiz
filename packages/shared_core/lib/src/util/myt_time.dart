/// Malaysia is a fixed UTC+8 (no DST). We display all timestamps in this zone.
const Duration _mytOffset = Duration(hours: 8);

const List<String> _monthAbbr = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

/// Returns the Malaysia (UTC+8) wall-clock for [instant] as a plain DateTime
/// whose fields already hold MYT values. [instant] is normalised to UTC first,
/// so it is correct whether the source DateTime is flagged UTC or local.
DateTime toMyt(DateTime instant) => instant.toUtc().add(_mytOffset);

String _2(int n) => n.toString().padLeft(2, '0');

/// e.g. "02/01/2026 04:05"
String formatMytDateTime(DateTime instant) {
  final t = toMyt(instant);
  return '${_2(t.day)}/${_2(t.month)}/${t.year} ${_2(t.hour)}:${_2(t.minute)}';
}

/// e.g. "2 Jan 2026"
String formatMytDate(DateTime instant) {
  final t = toMyt(instant);
  return '${t.day} ${_monthAbbr[t.month - 1]} ${t.year}';
}

/// e.g. "04:05"
String formatMytTime(DateTime instant) {
  final t = toMyt(instant);
  return '${_2(t.hour)}:${_2(t.minute)}';
}
