import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../domain/entities/debt.dart';
import '../../domain/entities/finance_transaction.dart';
import '../../domain/entities/installment.dart';

class ExportResult {
  const ExportResult({
    required this.filePath,
    required this.fileName,
    required this.content,
    required this.format,
  });

  final String filePath;
  final String fileName;
  final String content;
  final String format; // CSV | JSON
}

/// Exportador local 100% offline a CSV y JSON desde los registros de SQLite.
abstract final class BackupExporter {
  static String buildTransactionsAndDebtsCsv({
    required List<FinanceTransaction> transactions,
    required List<Debt> debts,
    required List<Installment> installments,
  }) {
    final buffer = StringBuffer();

    buffer.writeln(
      'SECCION,ID,FECHA,TIPO,CATEGORIA_O_CONTRA_PARTE,CUENTA_O_FRECUENCIA,MONEDA,MONTO,TASA_USD,TASA_VES_POR_USD,EQUIVALENTE_USD,ESTADO_O_HORMIGA,NOTA',
    );

    for (final tx in transactions) {
      buffer.writeln([
        'MOVIMIENTO',
        tx.id,
        tx.occurredAt.toIso8601String(),
        tx.isIncome ? 'INGRESO' : 'EGRESO',
        tx.category,
        tx.accountName,
        tx.currency,
        tx.amount.toStringAsFixed(2),
        tx.fxRateToUsd.toStringAsFixed(6),
        tx.fxRateVesPerUsd.toStringAsFixed(2),
        tx.amountUsd.toStringAsFixed(2),
        tx.isAntExpense ? 'HORMIGA' : 'NORMAL',
        tx.note,
      ].map(_escapeCsv).join(','));
    }

    for (final debt in debts) {
      buffer.writeln([
        'DEUDA',
        debt.id,
        debt.startDate.toIso8601String(),
        debt.direction == DebtDirection.payable ? 'POR_PAGAR' : 'POR_COBRAR',
        debt.counterparty,
        debt.frequency.dbValue,
        debt.currency,
        debt.totalAmount.toStringAsFixed(2),
        debt.fxRateToUsd.toStringAsFixed(6),
        '',
        debt.totalAmountUsd.toStringAsFixed(2),
        '${debt.status.toUpperCase()} (PAGADO:${debt.paidAmount.toStringAsFixed(2)})',
        '${debt.title}${debt.notes.isNotEmpty ? ' - ${debt.notes}' : ''}',
      ].map(_escapeCsv).join(','));
    }

    for (final inst in installments) {
      buffer.writeln([
        'CUOTA',
        inst.id,
        inst.dueDate.toIso8601String(),
        'CUOTA_${inst.installmentNumber}',
        inst.debtId,
        '',
        '',
        inst.amount.toStringAsFixed(2),
        '',
        '',
        '',
        inst.isPaid ? 'PAGADA' : 'PENDIENTE',
        'Abonado: ${inst.paidAmount.toStringAsFixed(2)}',
      ].map(_escapeCsv).join(','));
    }

    return buffer.toString();
  }

  static String buildJsonBackup(Map<String, dynamic> payload) {
    const encoder = JsonEncoder.withIndent('  ');
    return encoder.convert(payload);
  }

  static Future<ExportResult> writeExportFile({
    required String content,
    required String extension,
    required String prefix,
  }) async {
    final baseDir = await getApplicationDocumentsDirectory();
    final backupDir = Directory(p.join(baseDir.path, 'kaudal_backups'));
    if (!await backupDir.exists()) {
      await backupDir.create(recursive: true);
    }

    final now = DateTime.now();
    final stamp =
        '${now.year}${_pad(now.month)}${_pad(now.day)}_${_pad(now.hour)}${_pad(now.minute)}${_pad(now.second)}';
    final fileName = '${prefix}_$stamp.$extension';
    final filePath = p.join(backupDir.path, fileName);
    final file = File(filePath);
    await file.writeAsString(content, flush: true);

    return ExportResult(
      filePath: filePath,
      fileName: fileName,
      content: content,
      format: extension.toUpperCase(),
    );
  }

  static Future<List<FileSystemEntity>> listLocalBackups() async {
    final baseDir = await getApplicationDocumentsDirectory();
    final backupDir = Directory(p.join(baseDir.path, 'kaudal_backups'));
    if (!await backupDir.exists()) return [];
    final items = await backupDir.list().toList();
    items.sort((a, b) => b.path.compareTo(a.path));
    return items;
  }

  static String _escapeCsv(String value) {
    final needsQuotes =
        value.contains(',') || value.contains('"') || value.contains('\n');
    if (!needsQuotes) return value;
    return '"${value.replaceAll('"', '""')}"';
  }

  static String _pad(int value) => value.toString().padLeft(2, '0');
}
