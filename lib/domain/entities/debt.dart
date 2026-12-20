enum DebtDirection {
  payable,
  receivable;

  String get dbValue => name;

  String get label =>
      this == DebtDirection.payable ? 'Por pagar' : 'Por cobrar';

  static DebtDirection fromDb(String value) {
    return value == 'receivable'
        ? DebtDirection.receivable
        : DebtDirection.payable;
  }
}

enum InstallmentFrequency {
  weekly,
  biweekly,
  monthly,
  custom,
  single;

  String get dbValue => name;

  String get label => switch (this) {
        InstallmentFrequency.weekly => 'Semanal',
        InstallmentFrequency.biweekly => 'Quincenal (15 días)',
        InstallmentFrequency.monthly => 'Mensual',
        InstallmentFrequency.custom => 'Personalizada',
        InstallmentFrequency.single => 'Pago único',
      };

  static InstallmentFrequency fromDb(String value) {
    return InstallmentFrequency.values.firstWhere(
      (item) => item.name == value,
      orElse: () => InstallmentFrequency.monthly,
    );
  }
}

class Debt {
  const Debt({
    required this.id,
    required this.userId,
    required this.direction,
    required this.title,
    required this.counterparty,
    required this.totalAmount,
    required this.paidAmount,
    required this.currency,
    required this.fxRateToUsd,
    required this.frequency,
    required this.installmentCount,
    required this.startDate,
    required this.notes,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String userId;
  final DebtDirection direction;
  final String title;
  final String counterparty;
  final double totalAmount;
  final double paidAmount;
  final String currency;
  final double fxRateToUsd;
  final InstallmentFrequency frequency;
  final int installmentCount;
  final DateTime startDate;
  final String notes;
  final String status; // active | settled
  final DateTime createdAt;
  final DateTime updatedAt;

  double get remainingAmount {
    final diff = totalAmount - paidAmount;
    return diff <= 0.005 ? 0.0 : diff;
  }

  double get progress =>
      totalAmount <= 0 ? 1.0 : (paidAmount / totalAmount).clamp(0.0, 1.0);

  bool get isSettled => status == 'settled' || remainingAmount <= 0.005;

  double get totalAmountUsd => totalAmount * fxRateToUsd;
  double get remainingAmountUsd => remainingAmount * fxRateToUsd;

  Debt copyWith({
    DebtDirection? direction,
    String? title,
    String? counterparty,
    double? totalAmount,
    double? paidAmount,
    String? currency,
    double? fxRateToUsd,
    InstallmentFrequency? frequency,
    int? installmentCount,
    DateTime? startDate,
    String? notes,
    String? status,
    DateTime? updatedAt,
  }) {
    return Debt(
      id: id,
      userId: userId,
      direction: direction ?? this.direction,
      title: title ?? this.title,
      counterparty: counterparty ?? this.counterparty,
      totalAmount: totalAmount ?? this.totalAmount,
      paidAmount: paidAmount ?? this.paidAmount,
      currency: currency ?? this.currency,
      fxRateToUsd: fxRateToUsd ?? this.fxRateToUsd,
      frequency: frequency ?? this.frequency,
      installmentCount: installmentCount ?? this.installmentCount,
      startDate: startDate ?? this.startDate,
      notes: notes ?? this.notes,
      status: status ?? this.status,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, Object?> toMap() => {
        'id': id,
        'user_id': userId,
        'direction': direction.dbValue,
        'title': title,
        'counterparty': counterparty,
        'total_amount': totalAmount,
        'paid_amount': paidAmount,
        'currency': currency.toUpperCase(),
        'fx_rate_to_usd': fxRateToUsd,
        'frequency': frequency.dbValue,
        'installment_count': installmentCount,
        'start_date': _dateOnlyIso(startDate),
        'notes': notes,
        'status': status,
        'created_at': createdAt.toIso8601String(),
        'updated_at': updatedAt.toIso8601String(),
      };

  factory Debt.fromMap(Map<String, Object?> map) {
    return Debt(
      id: map['id'] as String,
      userId: map['user_id'] as String,
      direction: DebtDirection.fromDb(map['direction'] as String),
      title: map['title'] as String,
      counterparty: map['counterparty'] as String,
      totalAmount: (map['total_amount'] as num).toDouble(),
      paidAmount: (map['paid_amount'] as num).toDouble(),
      currency: map['currency'] as String,
      fxRateToUsd: (map['fx_rate_to_usd'] as num).toDouble(),
      frequency: InstallmentFrequency.fromDb(map['frequency'] as String),
      installmentCount: map['installment_count'] as int,
      startDate: DateTime.parse(map['start_date'] as String),
      notes: (map['notes'] as String?) ?? '',
      status: (map['status'] as String?) ?? 'active',
      createdAt: DateTime.parse(map['created_at'] as String),
      updatedAt: DateTime.parse(map['updated_at'] as String),
    );
  }

  static String _dateOnlyIso(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }
}
