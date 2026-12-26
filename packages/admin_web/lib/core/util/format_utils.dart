/// Returns up to two uppercase initials from [name], e.g. "Jane Doe" -> "JD".
///
/// Falls back to "S" when [name] is null or blank.
String initialsFrom(String? name) {
  if (name == null || name.trim().isEmpty) return 'S';
  final tokens = name.trim().split(RegExp(r'\s+'));
  final first = tokens.first[0];
  if (tokens.length == 1) return first.toUpperCase();
  return (first + tokens[1][0]).toUpperCase();
}
