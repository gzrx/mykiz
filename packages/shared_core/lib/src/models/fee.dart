import 'package:freezed_annotation/freezed_annotation.dart';

part 'fee.freezed.dart';
part 'fee.g.dart';

/// The kind of charge a [Fee] represents.
enum FeeKind {
  deposit,
  monthlyRent;

  /// Snake_case value stored in DB.
  String get dbValue => switch (this) {
        FeeKind.deposit => 'deposit',
        FeeKind.monthlyRent => 'monthly_rent',
      };

  /// Parse from DB snake_case string.
  static FeeKind fromDb(String value) => FeeKind.values.firstWhere(
        (k) => k.dbValue == value,
        orElse: () => throw ArgumentError('Unknown FeeKind: $value'),
      );
}

/// The payment status of a [Fee].
enum FeeStatus {
  unpaid,
  paid,
  refunded;

  /// Snake_case value stored in DB.
  String get dbValue => switch (this) {
        FeeStatus.unpaid => 'unpaid',
        FeeStatus.paid => 'paid',
        FeeStatus.refunded => 'refunded',
      };

  /// Parse from DB snake_case string.
  static FeeStatus fromDb(String value) => FeeStatus.values.firstWhere(
        (s) => s.dbValue == value,
        orElse: () => throw ArgumentError('Unknown FeeStatus: $value'),
      );
}

/// A single fee/charge ledger entry for an accommodation application
/// (deposit or monthly rent), tracked through Stripe payment.
@freezed
class Fee with _$Fee {
  const factory Fee({
    required String id,
    required String applicationId,
    required String studentId,
    required String kind,
    DateTime? periodMonth,
    required double amount,
    required String currency,
    required String status,
    DateTime? paidAt,
    DateTime? refundedAt,
    required DateTime createdAt,
  }) = _Fee;

  factory Fee.fromJson(Map<String, dynamic> json) => _$FeeFromJson(json);
}
