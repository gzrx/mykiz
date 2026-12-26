/// Monthly room pricing lookup by room type.
class RoomPricing {
  RoomPricing._();

  /// Monthly rate in ringgit (MYR), keyed by room type.
  static const Map<String, double> rates = {
    'single': 680.0,
    'twin_sharing': 490.0,
  };

  /// Monthly rate in ringgit for [roomType].
  ///
  /// Throws [ArgumentError] if [roomType] is not recognized.
  static double monthlyRate(String roomType) =>
      rates[roomType] ?? (throw ArgumentError('Unknown room type: $roomType'));

  /// Monthly rate in sen (cents) for [roomType], for Stripe amounts.
  static int monthlyRateSen(String roomType) =>
      (monthlyRate(roomType) * 100).round();

  /// Human-facing display label for [roomType].
  static String label(String roomType) => switch (roomType) {
        'single' => 'Single Room',
        'twin_sharing' => 'Double Room',
        _ => roomType,
      };
}
