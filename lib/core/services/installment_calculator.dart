import '../../domain/entities/debt.dart';

class InstallmentDraft {
  const InstallmentDraft({
    required this.number,
    required this.dueDate,
    required this.amount,
  });

  final int number;
  final DateTime dueDate;
  final double amount;

  InstallmentDraft copyWith({
    DateTime? dueDate,
    double? amount,
  }) {
    return InstallmentDraft(
      number: number,
      dueDate: dueDate ?? this.dueDate,
      amount: amount ?? this.amount,
    );
  }
}

/// Calculadora pura de cuotas con fechas exactas sin desfase de calendario
/// y distribución exacta al centavo.
abstract final class InstallmentCalculator {
  /// Genera [count] cuotas a partir de [startDate] según [frequency].
  ///
  /// - [InstallmentFrequency.weekly]: +7 días calendario exactos por cuota.
  /// - [InstallmentFrequency.biweekly]: +15 días calendario exactos por cuota.
  /// - [InstallmentFrequency.monthly]: conserva el día ancla del mes original
  ///   (ej. 31 ene -> 28/29 feb -> 31 mar -> 30 abr -> 31 may) sin arrastrar desfase.
  /// - [InstallmentFrequency.custom]: +[customIntervalDays] días calendario por cuota.
  /// - [InstallmentFrequency.single]: 1 cuota única en [startDate].
  static List<InstallmentDraft> generate({
    required double totalAmount,
    required int count,
    required InstallmentFrequency frequency,
    required DateTime startDate,
    int customIntervalDays = 10,
  }) {
    if (totalAmount <= 0) {
      throw ArgumentError('El monto total debe ser mayor a 0.');
    }
    final effectiveCount = frequency == InstallmentFrequency.single ? 1 : count;
    if (effectiveCount < 1) {
      throw ArgumentError('El número de cuotas debe ser al menos 1.');
    }
    if (frequency == InstallmentFrequency.custom && customIntervalDays < 1) {
      throw ArgumentError('El intervalo personalizado debe ser de al menos 1 día.');
    }

    final anchor = DateTime(startDate.year, startDate.month, startDate.day);
    final amounts = splitExactAmounts(totalAmount, effectiveCount);

    return List<InstallmentDraft>.generate(effectiveCount, (index) {
      final dueDate = computeDueDate(
        anchorDate: anchor,
        index: index,
        frequency: frequency,
        customIntervalDays: customIntervalDays,
      );
      return InstallmentDraft(
        number: index + 1,
        dueDate: dueDate,
        amount: amounts[index],
      );
    });
  }

  /// Divide [totalAmount] en [count] cuotas exactas al centavo, garantizando
  /// que la suma de todas las cuotas coincida exactamente con [totalAmount].
  static List<double> splitExactAmounts(double totalAmount, int count) {
    final totalCents = (totalAmount * 100).round();
    final baseCents = totalCents ~/ count;
    final remainder = totalCents % count;

    return List<double>.generate(count, (index) {
      // Asigna el resto de centavos a las últimas cuotas para mantener cuotas iniciales limpias
      final extra = index >= (count - remainder) ? 1 : 0;
      return (baseCents + extra) / 100.0;
    });
  }

  /// Calcula la fecha exacta de la cuota [index] (base 0) sin desfase por DST ni meses cortos.
  static DateTime computeDueDate({
    required DateTime anchorDate,
    required int index,
    required InstallmentFrequency frequency,
    int customIntervalDays = 10,
  }) {
    final base = DateTime(anchorDate.year, anchorDate.month, anchorDate.day);
    if (index == 0) return base;

    return switch (frequency) {
      InstallmentFrequency.single => base,
      InstallmentFrequency.weekly =>
        DateTime(base.year, base.month, base.day + (7 * index)),
      InstallmentFrequency.biweekly =>
        DateTime(base.year, base.month, base.day + (15 * index)),
      InstallmentFrequency.custom =>
        DateTime(base.year, base.month, base.day + (customIntervalDays * index)),
      InstallmentFrequency.monthly => _addMonthsAnchored(base, index),
    };
  }

  /// Permite editar la fecha de una sola cuota en la vista previa sin alterar las demás.
  static List<InstallmentDraft> updateSingleDate(
    List<InstallmentDraft> drafts,
    int index,
    DateTime newDate,
  ) {
    final normalized = DateTime(newDate.year, newDate.month, newDate.day);
    return [
      for (int i = 0; i < drafts.length; i++)
        i == index ? drafts[i].copyWith(dueDate: normalized) : drafts[i],
    ];
  }

  static DateTime _addMonthsAnchored(DateTime anchor, int monthsToAdd) {
    final totalMonths = (anchor.year * 12 + (anchor.month - 1)) + monthsToAdd;
    final targetYear = totalMonths ~/ 12;
    final targetMonth = (totalMonths % 12) + 1;
    final maxDay = _daysInMonth(targetYear, targetMonth);
    final targetDay = anchor.day > maxDay ? maxDay : anchor.day;
    return DateTime(targetYear, targetMonth, targetDay);
  }

  static int _daysInMonth(int year, int month) {
    return DateTime(year, month + 1, 0).day;
  }
}
