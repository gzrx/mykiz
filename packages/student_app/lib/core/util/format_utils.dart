// Pure formatting helpers shared by the dashboard masthead and profile screen.

const List<String> _weekdayAbbr = [
  'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun',
];

const List<String> _monthAbbr = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

/// Up to two uppercase initials from the first two whitespace-delimited tokens
/// of [name]. Single-token names yield one initial. Null/blank yields "S".
String initialsFrom(String? name) {
  if (name == null || name.trim().isEmpty) return 'S';
  final tokens = name.trim().split(RegExp(r'\s+'));
  final first = tokens.first[0];
  if (tokens.length == 1) return first.toUpperCase();
  return (first + tokens[1][0]).toUpperCase();
}

/// e.g. "Mon · 1 Jan" — weekday abbreviation, day-of-month, month abbreviation.
String formatMastheadDate(DateTime date) {
  final weekday = _weekdayAbbr[date.weekday - 1];
  final month = _monthAbbr[date.month - 1];
  return '$weekday · ${date.day} $month';
}

/// e.g. "1 Jan 2024" — day-of-month, month abbreviation, full year.
String formatLongDate(DateTime date) {
  final month = _monthAbbr[date.month - 1];
  return '${date.day} $month ${date.year}';
}
