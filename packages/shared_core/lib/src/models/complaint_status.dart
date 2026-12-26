/// Linear complaint status progression: submitted → in_progress → resolved.
enum ComplaintStatus {
  submitted,
  inProgress,
  resolved;

  /// Returns the next valid status, or null if already resolved.
  ComplaintStatus? get next => switch (this) {
        ComplaintStatus.submitted => ComplaintStatus.inProgress,
        ComplaintStatus.inProgress => ComplaintStatus.resolved,
        ComplaintStatus.resolved => null,
      };

  /// Validates whether transitioning to [target] is allowed.
  bool canTransitionTo(ComplaintStatus target) => next == target;

  /// Returns the previous status, or null if already at submitted.
  ComplaintStatus? get prev => switch (this) {
        ComplaintStatus.submitted => null,
        ComplaintStatus.inProgress => ComplaintStatus.submitted,
        ComplaintStatus.resolved => ComplaintStatus.inProgress,
      };

  /// True when [other] is exactly one step away in either direction.
  ///
  /// Admins may move a complaint forward or backward one step at a time, so
  /// adjacency (not the forward-only [canTransitionTo]) governs their control.
  bool isAdjacentTo(ComplaintStatus other) => (index - other.index).abs() == 1;
}
