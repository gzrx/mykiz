/// Pure fee-accrual logic for monthly-room accommodation billing.
///
/// Month 1 of a tenancy is covered by the deposit fee collected at
/// submission time; monthly rent accrues lazily starting from month 2.

/// First-of-month markers for tenancy months 2..N that have already begun.
///
/// Month 1 is covered by the deposit; future months (relative to [now]) are
/// excluded, and no period is ever returned past the calendar month
/// containing [tenancyEnd].
List<DateTime> monthlyRentPeriods({
  required DateTime tenancyStart,
  required DateTime tenancyEnd,
  required DateTime now,
}) {
  final firstRent = DateTime(tenancyStart.year, tenancyStart.month + 1, 1);
  final endMonth = DateTime(tenancyEnd.year, tenancyEnd.month, 1);
  final capMonth = DateTime(now.year, now.month, 1);
  final last = endMonth.isBefore(capMonth) ? endMonth : capMonth;
  final out = <DateTime>[];
  var cur = firstRent;
  while (!cur.isAfter(last)) {
    out.add(cur);
    cur = DateTime(cur.year, cur.month + 1, 1);
  }
  return out;
}
