class UserAccount {
  const UserAccount({
    required this.id,
    required this.fullName,
    required this.email,
    required this.preferredCurrency,
    required this.antExpenseThresholdUsd,
    required this.createdAt,
  });

  final String id;
  final String fullName;
  final String email;
  final String preferredCurrency;
  final double antExpenseThresholdUsd;
  final DateTime createdAt;

  UserAccount copyWith({
    String? fullName,
    String? email,
    String? preferredCurrency,
    double? antExpenseThresholdUsd,
  }) {
    return UserAccount(
      id: id,
      fullName: fullName ?? this.fullName,
      email: email ?? this.email,
      preferredCurrency: preferredCurrency ?? this.preferredCurrency,
      antExpenseThresholdUsd:
          antExpenseThresholdUsd ?? this.antExpenseThresholdUsd,
      createdAt: createdAt,
    );
  }

  Map<String, Object?> toJson() => {
        'id': id,
        'full_name': fullName,
        'email': email,
        'preferred_currency': preferredCurrency,
        'ant_expense_threshold_usd': antExpenseThresholdUsd,
        'created_at': createdAt.toIso8601String(),
      };

  factory UserAccount.fromMap(Map<String, Object?> map) {
    return UserAccount(
      id: map['id'] as String,
      fullName: map['full_name'] as String,
      email: map['email'] as String,
      preferredCurrency: (map['preferred_currency'] as String?) ?? 'USD',
      antExpenseThresholdUsd:
          ((map['ant_expense_threshold_usd'] as num?) ?? 10.0).toDouble(),
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }
}
