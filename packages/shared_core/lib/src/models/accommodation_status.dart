/// Accommodation application status state machine.
///
/// Valid transitions:
/// - pendingPayment → submitted, rejected
/// - submitted → approved, rejected
/// - approved → checkedIn
/// - checkedIn → checkedOut
/// - checkedOut → (terminal)
/// - rejected → (terminal)
enum AccommodationStatus {
  pendingPayment,
  submitted,
  approved,
  checkedIn,
  checkedOut,
  rejected;

  /// Snake_case value stored in DB.
  String get dbValue => switch (this) {
        AccommodationStatus.pendingPayment => 'pending_payment',
        AccommodationStatus.submitted => 'submitted',
        AccommodationStatus.approved => 'approved',
        AccommodationStatus.checkedIn => 'checked_in',
        AccommodationStatus.checkedOut => 'checked_out',
        AccommodationStatus.rejected => 'rejected',
      };

  /// Parse from DB snake_case string.
  static AccommodationStatus fromDb(String value) =>
      AccommodationStatus.values.firstWhere(
        (s) => s.dbValue == value,
        orElse: () => throw ArgumentError('Unknown AccommodationStatus: $value'),
      );

  /// Valid transitions from this status.
  List<AccommodationStatus> get validTransitions => switch (this) {
        AccommodationStatus.pendingPayment => [
          AccommodationStatus.submitted,
          AccommodationStatus.rejected,
        ],
        AccommodationStatus.submitted => [
          AccommodationStatus.approved,
          AccommodationStatus.rejected,
        ],
        AccommodationStatus.approved => [AccommodationStatus.checkedIn],
        AccommodationStatus.checkedIn => [AccommodationStatus.checkedOut],
        AccommodationStatus.checkedOut => [],
        AccommodationStatus.rejected => [],
      };

  /// Validates whether transitioning to [target] is allowed.
  bool canTransitionTo(AccommodationStatus target) =>
      validTransitions.contains(target);

  /// Whether this status counts as "active" (blocks new submissions of same type).
  bool get isActive =>
      this == pendingPayment ||
      this == submitted ||
      this == approved ||
      this == checkedIn;

  /// Whether this is a terminal state (allows new submissions).
  bool get isTerminal => this == checkedOut || this == rejected;
}
