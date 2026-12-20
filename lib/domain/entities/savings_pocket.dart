class SavingsPocket {
  const SavingsPocket({
    required this.id,
    required this.userId,
    required this.name,
    required this.targetAmount,
    required this.currentAmount,
    required this.currency,
    required this.colorHex,
    required this.iconName,
    this.targetDate,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String userId;
  final String name;
  final double targetAmount;
  final double currentAmount;
  final String currency;
  final String colorHex;
  final String iconName;
  final DateTime? targetDate;
  final DateTime createdAt;
  final DateTime updatedAt;

  double get progress => targetAmount <= 0
      ? 1.0
      : (currentAmount / targetAmount).clamp(0.0, 1.0);

  double get remainingAmount {
    final diff = targetAmount - currentAmount;
    return diff <= 0.005 ? 0.0 : diff;
  }

  bool get isCompleted => targetAmount > 0 && currentAmount >= targetAmount;

  SavingsPocket copyWith({
    String? name,
    double? targetAmount,
    double? currentAmount,
    String? currency,
    String? colorHex,
    String? iconName,
    DateTime? targetDate,
    bool clearTargetDate = false,
    DateTime? updatedAt,
  }) {
    return SavingsPocket(
      id: id,
      userId: userId,
      name: name ?? this.name,
      targetAmount: targetAmount ?? this.targetAmount,
      currentAmount: currentAmount ?? this.currentAmount,
      currency: currency ?? this.currency,
      colorHex: colorHex ?? this.colorHex,
      iconName: iconName ?? this.iconName,
      targetDate: clearTargetDate ? null : (targetDate ?? this.targetDate),
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, Object?> toMap() => {
        'id': id,
        'user_id': userId,
        'name': name,
        'target_amount': targetAmount,
        'current_amount': currentAmount,
        'currency': currency.toUpperCase(),
        'color_hex': colorHex,
        'icon_name': iconName,
        'target_date': targetDate?.toIso8601String(),
        'created_at': createdAt.toIso8601String(),
        'updated_at': updatedAt.toIso8601String(),
      };

  factory SavingsPocket.fromMap(Map<String, Object?> map) {
    return SavingsPocket(
      id: map['id'] as String,
      userId: map['user_id'] as String,
      name: map['name'] as String,
      targetAmount: (map['target_amount'] as num).toDouble(),
      currentAmount: (map['current_amount'] as num).toDouble(),
      currency: map['currency'] as String,
      colorHex: (map['color_hex'] as String?) ?? '#0066FF',
      iconName: (map['icon_name'] as String?) ?? 'savings',
      targetDate: map['target_date'] != null
          ? DateTime.parse(map['target_date'] as String)
          : null,
      createdAt: DateTime.parse(map['created_at'] as String),
      updatedAt: DateTime.parse(map['updated_at'] as String),
    );
  }
}
