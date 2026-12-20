class DebtPayment {
  const DebtPayment({
    required this.id,
    required this.debtId,
    this.installmentId,
    required this.userId,
    required this.amount,
    required this.currency,
    required this.fxRateToUsd,
    required this.note,
    required this.paidAt,
  });

  final String id;
  final String debtId;
  final String? installmentId;
  final String userId;
  final double amount;
  final String currency;
  final double fxRateToUsd;
  final String note;
  final DateTime paidAt;

  Map<String, Object?> toMap() => {
        'id': id,
        'debt_id': debtId,
        'installment_id': installmentId,
        'user_id': userId,
        'amount': amount,
        'currency': currency.toUpperCase(),
        'fx_rate_to_usd': fxRateToUsd,
        'note': note,
        'paid_at': paidAt.toIso8601String(),
      };

  factory DebtPayment.fromMap(Map<String, Object?> map) {
    return DebtPayment(
      id: map['id'] as String,
      debtId: map['debt_id'] as String,
      installmentId: map['installment_id'] as String?,
      userId: map['user_id'] as String,
      amount: (map['amount'] as num).toDouble(),
      currency: map['currency'] as String,
      fxRateToUsd: (map['fx_rate_to_usd'] as num).toDouble(),
      note: (map['note'] as String?) ?? '',
      paidAt: DateTime.parse(map['paid_at'] as String),
    );
  }
}
