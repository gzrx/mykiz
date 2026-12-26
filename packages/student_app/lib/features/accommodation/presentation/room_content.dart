/// One "Room Featured" bullet: a bold [title] and a short [blurb].
class RoomFeature {
  const RoomFeature(this.title, this.blurb);
  final String title;
  final String blurb;
}

/// Static, presentation-only marketing content for a room type: photos and
/// copy adapted from the official KIZ website room ads. Label and monthly rate
/// are NOT stored here — they come from `RoomPricing`.
class RoomContent {
  const RoomContent({
    required this.heroAsset,
    required this.galleryAssets,
    required this.tagline,
    required this.description,
    required this.features,
    required this.amenities,
  });

  /// Lead photo. Always equals [galleryAssets].first.
  final String heroAsset;

  /// Ordered gallery: hero first, then room shots, then shared-facility shots.
  final List<String> galleryAssets;

  /// One-line hook shown under the title.
  final String tagline;

  /// Marketing paragraph.
  final String description;

  /// "Room Featured" checklist.
  final List<RoomFeature> features;

  /// Facilities & amenities chip labels.
  final List<String> amenities;

  static const _commonBathroomSink = 'assets/rooms/common/bathroom-sink.jpg';
  static const _commonBathroomFaucets =
      'assets/rooms/common/bathroom-faucets.jpg';
  static const _commonLobby = 'assets/rooms/common/office-lobby.jpg';
  static const _commonBirdsEye = 'assets/rooms/common/kiz-birds-eye.jpg';

  static const _single = RoomContent(
    heroAsset: 'assets/rooms/single/single-01.jpg',
    galleryAssets: [
      'assets/rooms/single/single-01.jpg',
      'assets/rooms/single/single-02.jpg',
      'assets/rooms/single/single-03.jpg',
      _commonBathroomSink,
      _commonLobby,
      _commonBirdsEye,
    ],
    tagline: 'Your own private space to study and thrive.',
    description:
        'Enjoy privacy, comfort, and convenience with the Single Room at '
        'Kolej Ibu Zain (KIZ) — the perfect choice for students who prefer a '
        'personal space to study, relax, and thrive in university life. '
        'Designed for independent living, it offers a quiet, secure '
        'environment while keeping you connected to every essential student '
        'facility.',
    features: [
      RoomFeature('Fully Furnished',
          'Bed, study desk, wardrobe & essential furniture included.'),
      RoomFeature('Private & Quiet',
          'A personal room for focused study and proper rest.'),
      RoomFeature('High-Speed WiFi',
          'Stay connected for studies & entertainment.'),
      RoomFeature(
          'Air-Conditioned', 'A cool, refreshing space for relaxation.'),
      RoomFeature('Own Bathroom',
          'Your own clean, well-maintained bathroom facilities.'),
      RoomFeature('Safe & Secure', '24/7 security for peace of mind.'),
    ],
    amenities: [
      'Air Conditioning',
      'Study Desk',
      'Free WiFi',
      'Own Bathroom',
      'Fan',
      'Wardrobe/Closet',
      'Hot Shower',
      'Tile Floor',
      'Cafeteria',
      'TV Room',
      'Convenience Store',
      'Vending Machines',
    ],
  );

  static const _twinSharing = RoomContent(
    heroAsset: 'assets/rooms/double/double-01.jpg',
    galleryAssets: [
      'assets/rooms/double/double-01.jpg',
      'assets/rooms/double/double-02.jpg',
      'assets/rooms/double/double-03.jpg',
      _commonBathroomFaucets,
      _commonLobby,
      _commonBirdsEye,
    ],
    tagline: 'Comfortable, affordable, shared living.',
    description:
        'Experience comfortable and affordable student living at Kolej Ibu '
        'Zain (KIZ) with the Double Room, designed for a perfect balance of '
        'privacy and shared space. Ideal for students who value a cozy, '
        'secure, and convenient environment for a productive and enjoyable '
        'university life.',
    features: [
      RoomFeature('Fully Furnished',
          'Two beds, study desks, wardrobes & essential furniture.'),
      RoomFeature('Spacious & Comfortable',
          'Designed for two, balancing personal and shared space.'),
      RoomFeature('High-Speed WiFi',
          'Stay connected for studies & entertainment.'),
      RoomFeature(
          'Air-Conditioned', 'A cool, refreshing space for relaxation.'),
      RoomFeature('Shared Bathroom',
          'Clean and well-maintained facilities for residents.'),
      RoomFeature('Safe & Secure', '24/7 security for peace of mind.'),
    ],
    amenities: [
      'Air Conditioning',
      'Study Desk',
      'Free WiFi',
      'Shared Bathroom',
      'Fan',
      'Wardrobe/Closet',
      'Hot Shower',
      'Tile Floor',
      'Cafeteria',
      'TV Room',
      'Convenience Store',
      'Vending Machines',
    ],
  );

  /// Content for [roomType]. Throws [ArgumentError] for unknown types.
  static RoomContent of(String roomType) => switch (roomType) {
        'single' => _single,
        'twin_sharing' => _twinSharing,
        _ => throw ArgumentError('Unknown room type: $roomType'),
      };
}
