import 'package:sqflite/sqflite.dart';

import '../../core/services/id_generator.dart';
import '../../core/services/password_hasher.dart';
import '../../domain/entities/debt.dart';
import '../../domain/entities/debt_payment.dart';
import '../../domain/entities/finance_transaction.dart';
import '../../domain/entities/fx_rate.dart';
import '../../domain/entities/installment.dart';
import '../../domain/entities/savings_pocket.dart';
import '../../domain/entities/user_account.dart';
import '../../domain/repositories/finance_repository.dart';
import '../database/kaudal_database.dart';

class AuthException implements Exception {
  const AuthException(this.message);
  final String message;

  @override
  String toString() => message;
}

class SqliteFinanceRepository implements FinanceRepository {
  SqliteFinanceRepository({KaudalDatabase? database})
      : _dbHelper = database ?? KaudalDatabase.instance;

  final KaudalDatabase _dbHelper;

  Future<Database> get _db => _dbHelper.database;

  @override
  Future<UserAccount> registerUser({
    required String fullName,
    required String email,
    required String password,
  }) async {
    final db = await _db;
    final normalizedEmail = email.trim().toLowerCase();
    final existing = await db.query(
      'users',
      columns: ['id'],
      where: 'LOWER(email) = ?',
      whereArgs: [normalizedEmail],
      limit: 1,
    );

    if (existing.isNotEmpty) {
      throw const AuthException(
        'Ya existe una cuenta registrada con este correo electrónico.',
      );
    }

    final now = DateTime.now();
    final userId = IdGenerator.nextId('usr');
    final passwordHash = PasswordHasher.hashPassword(password);

    final user = UserAccount(
      id: userId,
      fullName: fullName.trim(),
      email: normalizedEmail,
      preferredCurrency: 'USD',
      antExpenseThresholdUsd: 10.0,
      createdAt: now,
    );

    await db.transaction((txn) async {
      await txn.insert('users', {
        'id': user.id,
        'full_name': user.fullName,
        'email': user.email,
        'password_hash': passwordHash,
        'preferred_currency': user.preferredCurrency,
        'ant_expense_threshold_usd': user.antExpenseThresholdUsd,
        'created_at': user.createdAt.toIso8601String(),
      });

      // Tasas de referencia iniciales editables en cualquier momento
      await txn.insert('fx_rates', {
        'id': IdGenerator.nextId('fx'),
        'user_id': user.id,
        'base_currency': 'USD',
        'quote_currency': 'VES',
        'rate': FxRateSnapshot.defaults.usdToVes,
        'source_label': FxRateSnapshot.defaults.usdSource,
        'effective_at': now.toIso8601String(),
      });

      await txn.insert('fx_rates', {
        'id': IdGenerator.nextId('fx'),
        'user_id': user.id,
        'base_currency': 'USDT',
        'quote_currency': 'VES',
        'rate': FxRateSnapshot.defaults.usdtToVes,
        'source_label': FxRateSnapshot.defaults.usdtSource,
        'effective_at': now.toIso8601String(),
      });
    });

    return user;
  }

  @override
  Future<UserAccount?> authenticateUser({
    required String email,
    required String password,
  }) async {
    final db = await _db;
    final normalizedEmail = email.trim().toLowerCase();
    final rows = await db.query(
      'users',
      where: 'LOWER(email) = ?',
      whereArgs: [normalizedEmail],
      limit: 1,
    );

    if (rows.isEmpty) return null;
    final row = rows.first;
    final storedHash = row['password_hash'] as String;
    final valid = PasswordHasher.verifyPassword(password, storedHash);
    if (!valid) return null;
    return UserAccount.fromMap(row);
  }

  @override
  Future<UserAccount?> getUserById(String userId) async {
    final db = await _db;
    final rows = await db.query(
      'users',
      where: 'id = ?',
      whereArgs: [userId],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return UserAccount.fromMap(rows.first);
  }

  @override
  Future<void> updateUserPreferences({
    required String userId,
    String? fullName,
    String? preferredCurrency,
    double? antExpenseThresholdUsd,
  }) async {
    final db = await _db;
    final values = <String, Object?>{};
    if (fullName != null && fullName.trim().isNotEmpty) {
      values['full_name'] = fullName.trim();
    }
    if (preferredCurrency != null) {
      values['preferred_currency'] = preferredCurrency.toUpperCase();
    }
    if (antExpenseThresholdUsd != null && antExpenseThresholdUsd > 0) {
      values['ant_expense_threshold_usd'] = antExpenseThresholdUsd;
    }
    if (values.isEmpty) return;

    await db.update(
      'users',
      values,
      where: 'id = ?',
      whereArgs: [userId],
    );
  }

  @override
  Future<List<FxRate>> getFxRates(String userId) async {
    final db = await _db;
    final rows = await db.query(
      'fx_rates',
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'effective_at DESC',
      limit: 60,
    );
    return rows.map(FxRate.fromMap).toList();
  }

  @override
  Future<FxRateSnapshot> getLatestFxSnapshot(String userId) async {
    final db = await _db;
    final usdRows = await db.query(
      'fx_rates',
      where: 'user_id = ? AND base_currency = ? AND quote_currency = ?',
      whereArgs: [userId, 'USD', 'VES'],
      orderBy: 'effective_at DESC',
      limit: 1,
    );

    final usdtRows = await db.query(
      'fx_rates',
      where: 'user_id = ? AND base_currency = ? AND quote_currency = ?',
      whereArgs: [userId, 'USDT', 'VES'],
      orderBy: 'effective_at DESC',
      limit: 1,
    );

    final usdRate = usdRows.isNotEmpty
        ? FxRate.fromMap(usdRows.first)
        : null;
    final usdtRate = usdtRows.isNotEmpty
        ? FxRate.fromMap(usdtRows.first)
        : null;

    DateTime? latest;
    if (usdRate != null && usdtRate != null) {
      latest = usdRate.effectiveAt.isAfter(usdtRate.effectiveAt)
          ? usdRate.effectiveAt
          : usdtRate.effectiveAt;
    } else {
      latest = usdRate?.effectiveAt ?? usdtRate?.effectiveAt;
    }

    return FxRateSnapshot(
      usdToVes: usdRate?.rate ?? FxRateSnapshot.defaults.usdToVes,
      usdtToVes: usdtRate?.rate ?? FxRateSnapshot.defaults.usdtToVes,
      updatedAt: latest,
      usdSource: usdRate?.sourceLabel ?? FxRateSnapshot.defaults.usdSource,
      usdtSource: usdtRate?.sourceLabel ?? FxRateSnapshot.defaults.usdtSource,
    );
  }

  @override
  Future<FxRate> saveFxRate({
    required String userId,
    required String baseCurrency,
    required String quoteCurrency,
    required double rate,
    required String sourceLabel,
  }) async {
    final db = await _db;
    final entry = FxRate(
      id: IdGenerator.nextId('fx'),
      userId: userId,
      baseCurrency: baseCurrency.toUpperCase(),
      quoteCurrency: quoteCurrency.toUpperCase(),
      rate: rate,
      sourceLabel: sourceLabel.trim().isEmpty ? 'Manual' : sourceLabel.trim(),
      effectiveAt: DateTime.now(),
    );
    await db.insert('fx_rates', entry.toMap());
    return entry;
  }

  @override
  Future<List<FinanceTransaction>> getTransactions(String userId) async {
    final db = await _db;
    final rows = await db.query(
      'transactions',
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'occurred_at DESC, created_at DESC',
    );
    return rows.map(FinanceTransaction.fromMap).toList();
  }

  @override
  Future<void> upsertTransaction(FinanceTransaction transaction) async {
    final db = await _db;
    await db.insert(
      'transactions',
      transaction.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> deleteTransaction(String userId, String transactionId) async {
    final db = await _db;
    await db.delete(
      'transactions',
      where: 'id = ? AND user_id = ?',
      whereArgs: [transactionId, userId],
    );
  }

  @override
  Future<List<Debt>> getDebts(String userId) async {
    final db = await _db;
    final rows = await db.query(
      'debts',
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: "CASE WHEN status = 'active' THEN 0 ELSE 1 END, created_at DESC",
    );
    return rows.map(Debt.fromMap).toList();
  }

  @override
  Future<List<Installment>> getInstallmentsForUser(String userId) async {
    final db = await _db;
    final rows = await db.query(
      'installments',
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'due_date ASC, installment_number ASC',
    );
    return rows.map(Installment.fromMap).toList();
  }

  @override
  Future<List<DebtPayment>> getDebtPaymentsForUser(String userId) async {
    final db = await _db;
    final rows = await db.query(
      'debt_payments',
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'paid_at DESC',
    );
    return rows.map(DebtPayment.fromMap).toList();
  }

  @override
  Future<void> createDebtWithInstallments({
    required Debt debt,
    required List<Installment> installments,
  }) async {
    final db = await _db;
    await db.transaction((txn) async {
      await txn.insert(
        'debts',
        debt.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      for (final inst in installments) {
        await txn.insert(
          'installments',
          inst.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
  }

  @override
  Future<void> updateInstallmentDueDate({
    required String userId,
    required String installmentId,
    required DateTime newDueDate,
  }) async {
    final db = await _db;
    final iso =
        '${newDueDate.year.toString().padLeft(4, '0')}-${newDueDate.month.toString().padLeft(2, '0')}-${newDueDate.day.toString().padLeft(2, '0')}';
    await db.update(
      'installments',
      {'due_date': iso},
      where: 'id = ? AND user_id = ?',
      whereArgs: [installmentId, userId],
    );
  }

  @override
  Future<void> toggleInstallmentPaid({
    required String userId,
    required String debtId,
    required String installmentId,
    required bool isPaid,
  }) async {
    final db = await _db;
    final now = DateTime.now();

    await db.transaction((txn) async {
      final instRows = await txn.query(
        'installments',
        where: 'id = ? AND debt_id = ? AND user_id = ?',
        whereArgs: [installmentId, debtId, userId],
        limit: 1,
      );
      if (instRows.isEmpty) return;

      final debtRows = await txn.query(
        'debts',
        where: 'id = ? AND user_id = ?',
        whereArgs: [debtId, userId],
        limit: 1,
      );
      if (debtRows.isEmpty) return;

      final inst = Installment.fromMap(instRows.first);
      final debt = Debt.fromMap(debtRows.first);

      if (isPaid) {
        final pendingForInst = (inst.amount - inst.paidAmount).clamp(0.0, inst.amount);
        await txn.update(
          'installments',
          {
            'is_paid': 1,
            'paid_amount': inst.amount,
            'paid_at': now.toIso8601String(),
          },
          where: 'id = ?',
          whereArgs: [installmentId],
        );

        if (pendingForInst > 0.005) {
          await txn.insert('debt_payments', {
            'id': IdGenerator.nextId('dpay'),
            'debt_id': debtId,
            'installment_id': installmentId,
            'user_id': userId,
            'amount': _round2(pendingForInst),
            'currency': debt.currency,
            'fx_rate_to_usd': debt.fxRateToUsd,
            'note': 'Pago de cuota #${inst.installmentNumber}',
            'paid_at': now.toIso8601String(),
          });
        }
      } else {
        await txn.update(
          'installments',
          {
            'is_paid': 0,
            'paid_amount': 0.0,
            'paid_at': null,
          },
          where: 'id = ?',
          whereArgs: [installmentId],
        );
        await txn.delete(
          'debt_payments',
          where: 'debt_id = ? AND installment_id = ? AND user_id = ?',
          whereArgs: [debtId, installmentId, userId],
        );
      }

      await _recalculateDebtSummary(txn, debtId: debtId, userId: userId);
    });
  }

  @override
  Future<void> recordDebtPayment({
    required String userId,
    required String debtId,
    required double amount,
    required double fxRateToUsd,
    String? installmentId,
    String note = '',
  }) async {
    if (amount <= 0) return;
    final db = await _db;
    final now = DateTime.now();

    await db.transaction((txn) async {
      final debtRows = await txn.query(
        'debts',
        where: 'id = ? AND user_id = ?',
        whereArgs: [debtId, userId],
        limit: 1,
      );
      if (debtRows.isEmpty) return;
      final debt = Debt.fromMap(debtRows.first);

      final effectiveAmount = amount > debt.remainingAmount
          ? debt.remainingAmount
          : amount;
      if (effectiveAmount <= 0.005) return;

      await txn.insert('debt_payments', {
        'id': IdGenerator.nextId('dpay'),
        'debt_id': debtId,
        'installment_id': installmentId,
        'user_id': userId,
        'amount': _round2(effectiveAmount),
        'currency': debt.currency,
        'fx_rate_to_usd': fxRateToUsd,
        'note': note.trim().isEmpty ? 'Abono parcial' : note.trim(),
        'paid_at': now.toIso8601String(),
      });

      final instRows = await txn.query(
        'installments',
        where: 'debt_id = ? AND user_id = ?',
        whereArgs: [debtId, userId],
        orderBy: 'installment_number ASC',
      );

      final installments = instRows.map(Installment.fromMap).toList();
      if (installments.isNotEmpty) {
        // Prioriza la cuota elegida (si existe) y luego aplica el sobrante en orden
        final ordered = <Installment>[
          if (installmentId != null)
            ...installments.where((i) => i.id == installmentId && !i.isPaid),
          ...installments.where((i) => i.id != installmentId && !i.isPaid),
        ];

        var remainingToAllocate = effectiveAmount;
        for (final inst in ordered) {
          if (remainingToAllocate <= 0.005) break;
          final owed = (inst.amount - inst.paidAmount).clamp(0.0, inst.amount);
          if (owed <= 0.005) continue;

          final applied = remainingToAllocate >= owed ? owed : remainingToAllocate;
          final newPaid = _round2(inst.paidAmount + applied);
          final settled = (inst.amount - newPaid) <= 0.005;

          await txn.update(
            'installments',
            {
              'paid_amount': settled ? inst.amount : newPaid,
              'is_paid': settled ? 1 : 0,
              'paid_at': settled ? now.toIso8601String() : inst.paidAt?.toIso8601String(),
            },
            where: 'id = ?',
            whereArgs: [inst.id],
          );

          remainingToAllocate = _round2(remainingToAllocate - applied);
        }
      }

      await _recalculateDebtSummary(txn, debtId: debtId, userId: userId);
    });
  }

  Future<void> _recalculateDebtSummary(
    Transaction txn, {
    required String debtId,
    required String userId,
  }) async {
    final debtRows = await txn.query(
      'debts',
      where: 'id = ? AND user_id = ?',
      whereArgs: [debtId, userId],
      limit: 1,
    );
    if (debtRows.isEmpty) return;
    final totalAmount = (debtRows.first['total_amount'] as num).toDouble();

    final instRows = await txn.query(
      'installments',
      columns: ['paid_amount', 'amount', 'is_paid'],
      where: 'debt_id = ? AND user_id = ?',
      whereArgs: [debtId, userId],
    );

    double paidSum = 0.0;
    if (instRows.isNotEmpty) {
      for (final row in instRows) {
        final isPaid = ((row['is_paid'] as int?) ?? 0) == 1;
        final amount = (row['amount'] as num).toDouble();
        final paid = ((row['paid_amount'] as num?) ?? 0).toDouble();
        paidSum += isPaid ? amount : paid;
      }
    } else {
      final paymentRows = await txn.query(
        'debt_payments',
        columns: ['amount'],
        where: 'debt_id = ? AND user_id = ?',
        whereArgs: [debtId, userId],
      );
      for (final row in paymentRows) {
        paidSum += (row['amount'] as num).toDouble();
      }
    }

    final clampedPaid = _round2(paidSum.clamp(0.0, totalAmount));
    final isSettled = (totalAmount - clampedPaid) <= 0.005;

    await txn.update(
      'debts',
      {
        'paid_amount': isSettled ? totalAmount : clampedPaid,
        'status': isSettled ? 'settled' : 'active',
        'updated_at': DateTime.now().toIso8601String(),
      },
      where: 'id = ? AND user_id = ?',
      whereArgs: [debtId, userId],
    );
  }

  @override
  Future<void> deleteDebt(String userId, String debtId) async {
    final db = await _db;
    await db.delete(
      'debts',
      where: 'id = ? AND user_id = ?',
      whereArgs: [debtId, userId],
    );
  }

  @override
  Future<List<SavingsPocket>> getPockets(String userId) async {
    final db = await _db;
    final rows = await db.query(
      'pockets',
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'created_at DESC',
    );
    return rows.map(SavingsPocket.fromMap).toList();
  }

  @override
  Future<void> upsertPocket(SavingsPocket pocket) async {
    final db = await _db;
    await db.insert(
      'pockets',
      pocket.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> adjustPocketBalance({
    required String userId,
    required String pocketId,
    required double deltaAmount,
  }) async {
    final db = await _db;
    final rows = await db.query(
      'pockets',
      where: 'id = ? AND user_id = ?',
      whereArgs: [pocketId, userId],
      limit: 1,
    );
    if (rows.isEmpty) return;

    final current = (rows.first['current_amount'] as num).toDouble();
    final updated = _round2((current + deltaAmount).clamp(0.0, double.infinity));

    await db.update(
      'pockets',
      {
        'current_amount': updated,
        'updated_at': DateTime.now().toIso8601String(),
      },
      where: 'id = ? AND user_id = ?',
      whereArgs: [pocketId, userId],
    );
  }

  @override
  Future<void> deletePocket(String userId, String pocketId) async {
    final db = await _db;
    await db.delete(
      'pockets',
      where: 'id = ? AND user_id = ?',
      whereArgs: [pocketId, userId],
    );
  }

  @override
  Future<Map<String, dynamic>> buildExportPayload(String userId) async {
    final user = await getUserById(userId);
    final fxRates = await getFxRates(userId);
    final transactions = await getTransactions(userId);
    final debts = await getDebts(userId);
    final installments = await getInstallmentsForUser(userId);
    final debtPayments = await getDebtPaymentsForUser(userId);
    final pockets = await getPockets(userId);

    return {
      'app': 'Kaudal',
      'schema_version': KaudalDatabase.dbVersion,
      'exported_at': DateTime.now().toIso8601String(),
      'user': user?.toJson(),
      'fx_rates': fxRates.map((e) => e.toMap()).toList(),
      'transactions': transactions.map((e) => e.toMap()).toList(),
      'debts': debts.map((e) => e.toMap()).toList(),
      'installments': installments.map((e) => e.toMap()).toList(),
      'debt_payments': debtPayments.map((e) => e.toMap()).toList(),
      'pockets': pockets.map((e) => e.toMap()).toList(),
    };
  }

  static double _round2(double value) => (value * 100).round() / 100.0;
}
