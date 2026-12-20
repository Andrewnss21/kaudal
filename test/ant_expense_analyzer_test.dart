import 'package:flutter_test/flutter_test.dart';
import 'package:kaudal_app/core/services/ant_expense_analyzer.dart';
import 'package:kaudal_app/domain/entities/finance_transaction.dart';

void main() {
  group('AntExpenseAnalyzer', () {
    final now = DateTime(2026, 12, 19, 12, 0);

    FinanceTransaction makeTx({
      required String id,
      required double amountUsd,
      required String category,
      required String note,
      required int daysAgo,
      TransactionType type = TransactionType.expense,
    }) {
      final date = now.subtract(Duration(days: daysAgo));
      return FinanceTransaction(
        id: id,
        userId: 'usr_1',
        type: type,
        amount: amountUsd,
        currency: 'USD',
        fxRateToUsd: 1.0,
        fxRateVesPerUsd: 947.40,
        amountUsd: amountUsd,
        category: category,
        accountName: 'Efectivo',
        note: note,
        occurredAt: date,
        isAntExpense: false,
        createdAt: date,
        updatedAt: date,
      );
    }

    test('detecta compras pequeñas repetitivas en ventanas de 7 y 30 días', () {
      final txs = [
        makeTx(id: '1', amountUsd: 3.5, category: 'Café y Snacks', note: 'Café', daysAgo: 1),
        makeTx(id: '2', amountUsd: 4.0, category: 'Café y Snacks', note: 'Café', daysAgo: 3),
        makeTx(id: '3', amountUsd: 3.5, category: 'Café y Snacks', note: 'Café', daysAgo: 18),
        makeTx(id: '4', amountUsd: 120.0, category: 'Alimentación', note: 'Mercado', daysAgo: 2),
        makeTx(
          id: '5',
          amountUsd: 5.0,
          category: 'Otros ingresos',
          note: 'Vuelto',
          daysAgo: 1,
          type: TransactionType.income,
        ),
      ];

      final report7d = AntExpenseAnalyzer.analyze(
        transactions: txs,
        windowDays: 7,
        thresholdUsd: 10.0,
        referenceDate: now,
      );

      expect(report7d.transactionCount, 2);
      expect(report7d.totalUsd, 7.5);
      expect(report7d.groups.length, 1);
      expect(report7d.groups.first.count, 2);

      final report30d = AntExpenseAnalyzer.analyze(
        transactions: txs,
        windowDays: 30,
        thresholdUsd: 10.0,
        referenceDate: now,
      );

      expect(report30d.transactionCount, 3);
      expect(report30d.totalUsd, 11.0);
    });
  });
}
