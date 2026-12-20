class Installment {
  const Installment({
    required this.id,
    required this.debtId,
    required this.userId,
    required this.installmentNumber,
    required this.dueDate,
    required this.amount,
    required this.paidAmount,
    required this.isPaid,
    this.paidAt,
  });

  final String id;
  final String debtId;
  final String userId;
  final int installmentNumber;
  final DateTime dueDate;
  final double amount;
  final double paidAmount;
  final bool isPaid;
  final DateTime? paidAt;

  double get remainingAmount {
    if (isPaid) return 0.0;
    final diff = amount - paidAmount;
    return diff <= 0.005 ? 0.0 : diff;
  }

  bool get isOverdue {
    if (isPaid) return false;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final due = DateTime(dueDate.year, dueDate.month, dueDate.day);
    return due.isBefore(today);
  }

  Installment copyWith({
    DateTime? dueDate,
    double? amount,
    double? paidAmount,
    bool? isPaid,
    DateTime? paidAt,
    bool clearPaidAt = false,
  }) {
    return Installment(
      id: id,
      debtId: debtId,
      userId: userId,
      installmentNumber: installmentNumber,
      dueDate: dueDate ?? this.dueDate,
      amount: amount ?? this.amount,
      paidAmount: paidAmount ?? this.paidAmount,
      isPaid: isPaid ?? this.isPaid,
      paidAt: clearPaidAt ? null : (paidAt ?? this.paidAt),
    );
  }

  Map<String, Object?> toMap() => {
        'id': id,
        'debt_id': debtId,
        'user_id': userId,
        'installment_number': installmentNumber,
        'due_date': _dateOnlyIso(dueDate),
        'amount': amount,
        'paid_amount': paidAmount,
        'is_paid': isPaid ? 1 : 0,
        'paid_at': paidAt?.toIso8601String(),
      };

  factory Installment.fromMap(Map<String, Object?> map) {
    return Installment(
      id: map['id'] as String,
      debtId: map['debt_id'] as String,
      userId: map['user_id'] as String,
      installmentNumber: map['installment_number'] as int,
      dueDate: DateTime.parse(map['due_date'] as String),
      amount: (map['amount'] as num).toDouble(),
      paidAmount: ((map['paid_amount'] as num?) ?? 0).toDouble(),
      isPaid: ((map['is_paid'] as int?) ?? 0) == 1,
      paidAt: map['paid_at'] != null
          ? DateTime.parse(map['paid_at'] as String)
          : null,
    );
  }

  static String _dateOnlyIso(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }
}
