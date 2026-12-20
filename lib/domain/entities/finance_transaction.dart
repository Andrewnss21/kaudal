enum TransactionType {
  income,
  expense;

  String get dbValue => name;

  static TransactionType fromDb(String value) {
    return value == 'income' ? TransactionType.income : TransactionType.expense;
  }
}

class FinanceTransaction {
  const FinanceTransaction({
    required this.id,
    required this.userId,
    required this.type,
    required this.amount,
    required this.currency,
    required this.fxRateToUsd,
    required this.fxRateVesPerUsd,
    required this.amountUsd,
    required this.category,
    required this.accountName,
    required this.note,
    required this.occurredAt,
    required this.isAntExpense,
    this.relatedDebtId,
    this.relatedPocketId,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String userId;
  final TransactionType type;
  final double amount;
  final String currency;
  final double fxRateToUsd;
  final double fxRateVesPerUsd;
  final double amountUsd;
  final String category;
  final String accountName;
  final String note;
  final DateTime occurredAt;
  final bool isAntExpense;
  final String? relatedDebtId;
  final String? relatedPocketId;
  final DateTime createdAt;
  final DateTime updatedAt;

  bool get isIncome => type == TransactionType.income;
  bool get isExpense => type == TransactionType.expense;

  /// Valor histórico en bolívares conservando la tasa guardada en el momento.
  double get historicalAmountVes =>
      currency.toUpperCase() == 'VES' ? amount : amountUsd * fxRateVesPerUsd;

  FinanceTransaction copyWith({
    TransactionType? type,
    double? amount,
    String? currency,
    double? fxRateToUsd,
    double? fxRateVesPerUsd,
    double? amountUsd,
    String? category,
    String? accountName,
    String? note,
    DateTime? occurredAt,
    bool? isAntExpense,
    String? relatedDebtId,
    String? relatedPocketId,
    DateTime? updatedAt,
  }) {
    return FinanceTransaction(
      id: id,
      userId: userId,
      type: type ?? this.type,
      amount: amount ?? this.amount,
      currency: currency ?? this.currency,
      fxRateToUsd: fxRateToUsd ?? this.fxRateToUsd,
      fxRateVesPerUsd: fxRateVesPerUsd ?? this.fxRateVesPerUsd,
      amountUsd: amountUsd ?? this.amountUsd,
      category: category ?? this.category,
      accountName: accountName ?? this.accountName,
      note: note ?? this.note,
      occurredAt: occurredAt ?? this.occurredAt,
      isAntExpense: isAntExpense ?? this.isAntExpense,
      relatedDebtId: relatedDebtId ?? this.relatedDebtId,
      relatedPocketId: relatedPocketId ?? this.relatedPocketId,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, Object?> toMap() => {
        'id': id,
        'user_id': userId,
        'type': type.dbValue,
        'amount': amount,
        'currency': currency.toUpperCase(),
        'fx_rate_to_usd': fxRateToUsd,
        'fx_rate_ves_per_usd': fxRateVesPerUsd,
        'amount_usd': amountUsd,
        'category': category,
        'account_name': accountName,
        'note': note,
        'occurred_at': occurredAt.toIso8601String(),
        'is_ant_expense': isAntExpense ? 1 : 0,
        'related_debt_id': relatedDebtId,
        'related_pocket_id': relatedPocketId,
        'created_at': createdAt.toIso8601String(),
        'updated_at': updatedAt.toIso8601String(),
      };

  factory FinanceTransaction.fromMap(Map<String, Object?> map) {
    return FinanceTransaction(
      id: map['id'] as String,
      userId: map['user_id'] as String,
      type: TransactionType.fromDb(map['type'] as String),
      amount: (map['amount'] as num).toDouble(),
      currency: map['currency'] as String,
      fxRateToUsd: (map['fx_rate_to_usd'] as num).toDouble(),
      fxRateVesPerUsd: (map['fx_rate_ves_per_usd'] as num).toDouble(),
      amountUsd: (map['amount_usd'] as num).toDouble(),
      category: map['category'] as String,
      accountName: (map['account_name'] as String?) ?? 'Efectivo',
      note: (map['note'] as String?) ?? '',
      occurredAt: DateTime.parse(map['occurred_at'] as String),
      isAntExpense: ((map['is_ant_expense'] as int?) ?? 0) == 1,
      relatedDebtId: map['related_debt_id'] as String?,
      relatedPocketId: map['related_pocket_id'] as String?,
      createdAt: DateTime.parse(map['created_at'] as String),
      updatedAt: DateTime.parse(map['updated_at'] as String),
    );
  }
}
