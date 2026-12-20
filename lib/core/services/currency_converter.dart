import '../../domain/entities/fx_rate.dart';

/// Servicio puro para conversiones multimoneda (USD / VES / USDT)
/// y cálculo de tasas snapshot al momento del registro.
abstract final class CurrencyConverter {
  /// Devuelve el factor multiplicador para convertir 1 unidad de [currency] a USD.
  static double rateToUsd(String currency, FxRateSnapshot rates) {
    final code = currency.toUpperCase();
    return switch (code) {
      'USD' => 1.0,
      'VES' => rates.usdToVes > 0 ? 1.0 / rates.usdToVes : 0.0,
      'USDT' => rates.usdtToUsd,
      _ => 1.0,
    };
  }

  /// Convierte un monto en [currency] a USD usando [rates].
  static double toUsd(double amount, String currency, FxRateSnapshot rates) {
    final value = amount * rateToUsd(currency, rates);
    return _round(value, decimals: 6);
  }

  /// Convierte un monto en USD hacia [targetCurrency] usando [rates].
  static double fromUsd(
    double amountUsd,
    String targetCurrency,
    FxRateSnapshot rates,
  ) {
    final code = targetCurrency.toUpperCase();
    final result = switch (code) {
      'USD' => amountUsd,
      'VES' => amountUsd * rates.usdToVes,
      'USDT' => rates.usdtToUsd > 0 ? amountUsd / rates.usdtToUsd : amountUsd,
      _ => amountUsd,
    };
    return _round(result, decimals: 2);
  }

  /// Convierte directamente entre dos monedas soportadas (`USD`, `VES`, `USDT`).
  static double convert({
    required double amount,
    required String fromCurrency,
    required String toCurrency,
    required FxRateSnapshot rates,
  }) {
    final from = fromCurrency.toUpperCase();
    final to = toCurrency.toUpperCase();
    if (from == to) return _round(amount, decimals: 2);

    // Rutas directas sin pérdida por doble redondeo
    if (from == 'USD' && to == 'VES') {
      return _round(amount * rates.usdToVes, decimals: 2);
    }
    if (from == 'VES' && to == 'USD') {
      return rates.usdToVes > 0 ? _round(amount / rates.usdToVes, decimals: 2) : 0.0;
    }
    if (from == 'USDT' && to == 'VES') {
      return _round(amount * rates.usdtToVes, decimals: 2);
    }
    if (from == 'VES' && to == 'USDT') {
      return rates.usdtToVes > 0 ? _round(amount / rates.usdtToVes, decimals: 2) : 0.0;
    }
    if (from == 'USDT' && to == 'USD') {
      return _round(amount * rates.usdtToUsd, decimals: 2);
    }
    if (from == 'USD' && to == 'USDT') {
      return rates.usdtToUsd > 0 ? _round(amount / rates.usdtToUsd, decimals: 2) : 0.0;
    }

    final usd = toUsd(amount, from, rates);
    return fromUsd(usd, to, rates);
  }

  /// Calcula la tasa directa entre [fromCurrency] y [toCurrency] (1 unidad de from -> X de to).
  static double directRate({
    required String fromCurrency,
    required String toCurrency,
    required FxRateSnapshot rates,
  }) {
    final from = fromCurrency.toUpperCase();
    final to = toCurrency.toUpperCase();
    if (from == to) return 1.0;
    if (from == 'USD' && to == 'VES') return rates.usdToVes;
    if (from == 'VES' && to == 'USD') {
      return rates.usdToVes > 0 ? 1.0 / rates.usdToVes : 0.0;
    }
    if (from == 'USDT' && to == 'VES') return rates.usdtToVes;
    if (from == 'VES' && to == 'USDT') {
      return rates.usdtToVes > 0 ? 1.0 / rates.usdtToVes : 0.0;
    }
    if (from == 'USDT' && to == 'USD') return rates.usdtToUsd;
    if (from == 'USD' && to == 'USDT') {
      return rates.usdtToUsd > 0 ? 1.0 / rates.usdtToUsd : 0.0;
    }
    return 1.0;
  }

  static double _round(double value, {int decimals = 2}) {
    var factor = 1.0;
    for (int i = 0; i < decimals; i++) {
      factor *= 10.0;
    }
    return (value * factor).round() / factor;
  }
}
