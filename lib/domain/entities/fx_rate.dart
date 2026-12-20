class FxRate {
  const FxRate({
    required this.id,
    required this.userId,
    required this.baseCurrency,
    required this.quoteCurrency,
    required this.rate,
    required this.sourceLabel,
    required this.effectiveAt,
  });

  final String id;
  final String userId;
  final String baseCurrency;
  final String quoteCurrency;
  final double rate;
  final String sourceLabel;
  final DateTime effectiveAt;

  String get pairKey => '${baseCurrency.toUpperCase()}_${quoteCurrency.toUpperCase()}';

  Map<String, Object?> toMap() => {
        'id': id,
        'user_id': userId,
        'base_currency': baseCurrency.toUpperCase(),
        'quote_currency': quoteCurrency.toUpperCase(),
        'rate': rate,
        'source_label': sourceLabel,
        'effective_at': effectiveAt.toIso8601String(),
      };

  factory FxRate.fromMap(Map<String, Object?> map) {
    return FxRate(
      id: map['id'] as String,
      userId: map['user_id'] as String,
      baseCurrency: map['base_currency'] as String,
      quoteCurrency: map['quote_currency'] as String,
      rate: (map['rate'] as num).toDouble(),
      sourceLabel: (map['source_label'] as String?) ?? 'Manual',
      effectiveAt: DateTime.parse(map['effective_at'] as String),
    );
  }
}

class FxRateSnapshot {
  const FxRateSnapshot({
    required this.usdToVes,
    required this.usdtToVes,
    this.updatedAt,
    this.usdSource = 'BCV',
    this.usdtSource = 'Binance P2P',
  });

  static const FxRateSnapshot defaults = FxRateSnapshot(
    usdToVes: 947.40,
    usdtToVes: 965.00,
    usdSource: 'Referencia BCV',
    usdtSource: 'Referencia USDT',
  );

  final double usdToVes;
  final double usdtToVes;
  final DateTime? updatedAt;
  final String usdSource;
  final String usdtSource;

  double get usdtToUsd => usdToVes > 0 ? usdtToVes / usdToVes : 1.0;

  FxRateSnapshot copyWith({
    double? usdToVes,
    double? usdtToVes,
    DateTime? updatedAt,
    String? usdSource,
    String? usdtSource,
  }) {
    return FxRateSnapshot(
      usdToVes: usdToVes ?? this.usdToVes,
      usdtToVes: usdtToVes ?? this.usdtToVes,
      updatedAt: updatedAt ?? this.updatedAt,
      usdSource: usdSource ?? this.usdSource,
      usdtSource: usdtSource ?? this.usdtSource,
    );
  }
}
