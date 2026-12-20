import '../../domain/entities/finance_transaction.dart';
import '../constants/categories.dart';

class AntExpenseGroup {
  const AntExpenseGroup({
    required this.label,
    required this.category,
    required this.count,
    required this.totalUsd,
    required this.averageUsd,
    required this.transactions,
  });

  final String label;
  final String category;
  final int count;
  final double totalUsd;
  final double averageUsd;
  final List<FinanceTransaction> transactions;
}

class AntExpenseReport {
  const AntExpenseReport({
    required this.windowDays,
    required this.thresholdUsd,
    required this.totalUsd,
    required this.transactionCount,
    required this.repetitiveCount,
    required this.projectedAnnualUsd,
    required this.groups,
    required this.transactions,
  });

  final int windowDays;
  final double thresholdUsd;
  final double totalUsd;
  final int transactionCount;
  final int repetitiveCount;
  final double projectedAnnualUsd;
  final List<AntExpenseGroup> groups;
  final List<FinanceTransaction> transactions;

  bool get hasAlerts => transactionCount > 0;
}

/// Radar de gastos hormiga: detecta compras pequeñas repetitivas en ventanas de 7 y 30 días.
abstract final class AntExpenseAnalyzer {
  static bool isCandidate({
    required FinanceTransaction transaction,
    required double thresholdUsd,
  }) {
    if (!transaction.isExpense) return false;
    if (transaction.relatedDebtId != null || transaction.relatedPocketId != null) {
      return false;
    }
    if (transaction.isAntExpense) return true;
    return transaction.amountUsd > 0 && transaction.amountUsd <= thresholdUsd;
  }

  static AntExpenseReport analyze({
    required List<FinanceTransaction> transactions,
    required int windowDays,
    required double thresholdUsd,
    DateTime? referenceDate,
  }) {
    final now = referenceDate ?? DateTime.now();
    final cutoff = now.subtract(Duration(days: windowDays));

    final matching = transactions.where((tx) {
      if (tx.occurredAt.isBefore(cutoff) || tx.occurredAt.isAfter(now.add(const Duration(days: 1)))) {
        return false;
      }
      return isCandidate(transaction: tx, thresholdUsd: thresholdUsd);
    }).toList()
      ..sort((a, b) => b.occurredAt.compareTo(a.occurredAt));

    final groupedMap = <String, List<FinanceTransaction>>{};
    for (final tx in matching) {
      final cleanNote = tx.note.trim().toLowerCase();
      final key = cleanNote.isNotEmpty
          ? '${tx.category}::$cleanNote'
          : '${tx.category}::${tx.category.toLowerCase()}';
      groupedMap.putIfAbsent(key, () => []).add(tx);
    }

    final groups = <AntExpenseGroup>[];
    var repetitiveCount = 0;

    groupedMap.forEach((_, list) {
      final first = list.first;
      final sum = list.fold<double>(0.0, (acc, item) => acc + item.amountUsd);
      final label = first.note.trim().isNotEmpty ? first.note.trim() : first.category;
      final isTypical = KaudalCategories.byName(first.category).isTypicalAntCategory;

      if (list.length >= 2 || isTypical || list.any((t) => t.isAntExpense)) {
        if (list.length >= 2) {
          repetitiveCount += list.length;
        }
        groups.add(
          AntExpenseGroup(
            label: label,
            category: first.category,
            count: list.length,
            totalUsd: double.parse(sum.toStringAsFixed(2)),
            averageUsd: double.parse((sum / list.length).toStringAsFixed(2)),
            transactions: list,
          ),
        );
      }
    });

    groups.sort((a, b) {
      final byTotal = b.totalUsd.compareTo(a.totalUsd);
      if (byTotal != 0) return byTotal;
      return b.count.compareTo(a.count);
    });

    final totalUsd = matching.fold<double>(0.0, (acc, tx) => acc + tx.amountUsd);
    final annualMultiplier = windowDays <= 7 ? 52.0 : 12.0;

    return AntExpenseReport(
      windowDays: windowDays,
      thresholdUsd: thresholdUsd,
      totalUsd: double.parse(totalUsd.toStringAsFixed(2)),
      transactionCount: matching.length,
      repetitiveCount: repetitiveCount,
      projectedAnnualUsd:
          double.parse((totalUsd * annualMultiplier).toStringAsFixed(2)),
      groups: groups,
      transactions: matching,
    );
  }
}
