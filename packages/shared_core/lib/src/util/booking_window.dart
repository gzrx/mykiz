/// State of a booking's check-in window relative to "now".
enum CheckinWindowState { beforeOpen, open, missed }

/// The computed check-in window for a booking. All DateTimes are naive
/// MYT wall-clock values (same basis as [toMyt]'s output).
class CheckinWindow {
  const CheckinWindow({
    required this.state,
    required this.opensAt,
    required this.closesAt,
  });

  final CheckinWindowState state;
  final DateTime opensAt;
  final DateTime closesAt;
}

/// Classifies the check-in window `[S - graceBefore, S + graceAfter]`,
/// anchored to slot start [slotStartMyt]. Boundaries are inclusive.
///
/// All inputs must be in MYT wall-clock (compute now as `toMyt(DateTime.now())`).
CheckinWindow classifyCheckinWindow({
  required DateTime slotStartMyt,
  required int graceBeforeMinutes,
  required int graceAfterMinutes,
  required DateTime nowMyt,
}) {
  final opensAt = slotStartMyt.subtract(Duration(minutes: graceBeforeMinutes));
  final closesAt = slotStartMyt.add(Duration(minutes: graceAfterMinutes));

  final CheckinWindowState state;
  if (nowMyt.isBefore(opensAt)) {
    state = CheckinWindowState.beforeOpen;
  } else if (nowMyt.isAfter(closesAt)) {
    state = CheckinWindowState.missed;
  } else {
    state = CheckinWindowState.open;
  }
  return CheckinWindow(state: state, opensAt: opensAt, closesAt: closesAt);
}
