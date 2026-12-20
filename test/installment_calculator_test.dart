import 'package:flutter_test/flutter_test.dart';
import 'package:kaudal_app/core/services/installment_calculator.dart';
import 'package:kaudal_app/domain/entities/debt.dart';

void main() {
  group('InstallmentCalculator', () {
    test('divide montos no exactos al centavo sin perder ni un centavo', () {
      final drafts = InstallmentCalculator.generate(
        totalAmount: 100.00,
        count: 3,
        frequency: InstallmentFrequency.monthly,
        startDate: DateTime(2026, 1, 15),
      );

      expect(drafts.length, 3);
      expect(drafts[0].amount, 33.33);
      expect(drafts[1].amount, 33.33);
      expect(drafts[2].amount, 33.34);

      final sum = drafts.fold<double>(0.0, (acc, d) => acc + d.amount);
      expect(sum, closeTo(100.00, 0.0001));
    });

    test('cuotas mensuales ancladas al día 31 no arrastran desfase tras febrero', () {
      final drafts = InstallmentCalculator.generate(
        totalAmount: 400.00,
        count: 5,
        frequency: InstallmentFrequency.monthly,
        startDate: DateTime(2026, 1, 31),
      );

      expect(drafts[0].dueDate, DateTime(2026, 1, 31));
      expect(drafts[1].dueDate, DateTime(2026, 2, 28));
      expect(drafts[2].dueDate, DateTime(2026, 3, 31)); // Sin desfase
      expect(drafts[3].dueDate, DateTime(2026, 4, 30));
      expect(drafts[4].dueDate, DateTime(2026, 5, 31)); // Sin desfase
    });

    test('cuotas quincenales avanzan exactamente cada 15 días calendario', () {
      final drafts = InstallmentCalculator.generate(
        totalAmount: 150.00,
        count: 3,
        frequency: InstallmentFrequency.biweekly,
        startDate: DateTime(2026, 3, 1),
      );

      expect(drafts[0].dueDate, DateTime(2026, 3, 1));
      expect(drafts[1].dueDate, DateTime(2026, 3, 16));
      expect(drafts[2].dueDate, DateTime(2026, 3, 31));
    });

    test('cuotas semanales y personalizadas respetan intervalos exactos', () {
      final weekly = InstallmentCalculator.generate(
        totalAmount: 80.00,
        count: 3,
        frequency: InstallmentFrequency.weekly,
        startDate: DateTime(2026, 5, 1),
      );
      expect(weekly[0].dueDate, DateTime(2026, 5, 1));
      expect(weekly[1].dueDate, DateTime(2026, 5, 8));
      expect(weekly[2].dueDate, DateTime(2026, 5, 15));

      final custom = InstallmentCalculator.generate(
        totalAmount: 60.00,
        count: 3,
        frequency: InstallmentFrequency.custom,
        startDate: DateTime(2026, 5, 1),
        customIntervalDays: 10,
      );
      expect(custom[0].dueDate, DateTime(2026, 5, 1));
      expect(custom[1].dueDate, DateTime(2026, 5, 11));
      expect(custom[2].dueDate, DateTime(2026, 5, 21));
    });

    test('editar la fecha de una cuota no altera las fechas de las demás', () {
      final drafts = InstallmentCalculator.generate(
        totalAmount: 90.00,
        count: 3,
        frequency: InstallmentFrequency.biweekly,
        startDate: DateTime(2026, 4, 1),
      );

      final updated = InstallmentCalculator.updateSingleDate(
        drafts,
        1,
        DateTime(2026, 4, 20),
      );

      expect(updated[0].dueDate, DateTime(2026, 4, 1));
      expect(updated[1].dueDate, DateTime(2026, 4, 20));
      expect(updated[2].dueDate, DateTime(2026, 5, 1));
    });
  });
}
