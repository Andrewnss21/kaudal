import 'package:flutter_test/flutter_test.dart';
import 'package:kaudal_app/core/services/currency_converter.dart';
import 'package:kaudal_app/domain/entities/fx_rate.dart';

void main() {
  const rates = FxRateSnapshot(
    usdToVes: 947.40,
    usdtToVes: 965.00,
  );

  group('CurrencyConverter', () {
    test('convierte USD a VES y VES a USD con exactitud', () {
      expect(
        CurrencyConverter.convert(
          amount: 15.08,
          fromCurrency: 'USD',
          toCurrency: 'VES',
          rates: rates,
        ),
        closeTo(14286.79, 0.01),
      );

      expect(
        CurrencyConverter.convert(
          amount: 14283.62,
          fromCurrency: 'VES',
          toCurrency: 'USD',
          rates: rates,
        ),
        closeTo(15.08, 0.01),
      );
    });

    test('convierte USDT a VES y USDT a USD respetando la brecha real', () {
      final vesFromUsdt = CurrencyConverter.convert(
        amount: 100.0,
        fromCurrency: 'USDT',
        toCurrency: 'VES',
        rates: rates,
      );
      expect(vesFromUsdt, 96500.00);

      final usdFromUsdt = CurrencyConverter.convert(
        amount: 100.0,
        fromCurrency: 'USDT',
        toCurrency: 'USD',
        rates: rates,
      );
      expect(usdFromUsdt, closeTo(101.86, 0.01));
    });

    test('devuelve el mismo monto cuando moneda origen y destino son iguales', () {
      expect(
        CurrencyConverter.convert(
          amount: 250.75,
          fromCurrency: 'USD',
          toCurrency: 'USD',
          rates: rates,
        ),
        250.75,
      );
    });

    test('calcula rateToUsd correctamente para guardar snapshot histórico', () {
      expect(CurrencyConverter.rateToUsd('USD', rates), 1.0);
      expect(
        CurrencyConverter.rateToUsd('VES', rates),
        closeTo(1.0 / 947.40, 0.000001),
      );
      expect(
        CurrencyConverter.rateToUsd('USDT', rates),
        closeTo(965.00 / 947.40, 0.000001),
      );
    });
  });
}
