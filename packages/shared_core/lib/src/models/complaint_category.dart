/// Facility complaint categories used for triage and filtering.
///
/// The wire form (sent to and stored by the backend) is the lowercase enum
/// name; [label] is the human-facing display string.
enum ComplaintCategory {
  plumbing,
  electrical,
  furniture,
  cleanliness,
  internet,
  safety,
  other;

  /// The value stored in the database and sent over the wire.
  String get wire => name;

  /// Human-facing display label.
  String get label => switch (this) {
        ComplaintCategory.plumbing => 'Plumbing',
        ComplaintCategory.electrical => 'Electrical',
        ComplaintCategory.furniture => 'Furniture',
        ComplaintCategory.cleanliness => 'Cleanliness',
        ComplaintCategory.internet => 'Internet',
        ComplaintCategory.safety => 'Safety',
        ComplaintCategory.other => 'Other',
      };

  /// Parses a wire value, falling back to [ComplaintCategory.other] for any
  /// unrecognized input so old or malformed data never crashes the UI.
  static ComplaintCategory fromWire(String value) =>
      ComplaintCategory.values.firstWhere(
        (c) => c.wire == value,
        orElse: () => ComplaintCategory.other,
      );
}
