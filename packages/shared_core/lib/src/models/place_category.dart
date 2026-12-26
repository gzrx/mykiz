/// Categories used to group and filter directory places.
///
/// Wire form (DB + API) is the lowercase enum name; [label] is display text.
enum PlaceCategory {
  transport,
  library,
  dining,
  services,
  health,
  shopping,
  prayer,
  recreation;

  /// Value stored in the database and sent over the wire.
  String get wire => name;

  /// Human-facing display label.
  String get label => switch (this) {
        PlaceCategory.transport => 'Transport',
        PlaceCategory.library => 'Library',
        PlaceCategory.dining => 'Dining',
        PlaceCategory.services => 'Services',
        PlaceCategory.health => 'Health',
        PlaceCategory.shopping => 'Shopping',
        PlaceCategory.prayer => 'Prayer',
        PlaceCategory.recreation => 'Recreation',
      };

  /// Parses a wire value, falling back to [PlaceCategory.services] for any
  /// unrecognized input so malformed data never crashes the UI.
  static PlaceCategory fromWire(String value) => PlaceCategory.values.firstWhere(
        (c) => c.wire == value,
        orElse: () => PlaceCategory.services,
      );
}
