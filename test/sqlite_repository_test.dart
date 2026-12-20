import 'package:flutter_test/flutter_test.dart';
import 'package:kaudal_app/core/services/installment_calculator.dart';
import 'package:kaudal_app/core/services/password_hasher.dart';
import 'package:kaudal_app/data/database/kaudal_database.dart';
import 'package:kaudal_app/data/repositories/sqlite_finance_repository.dart';
import 'package:kaudal_app/domain/entities/debt.dart';
import 'package:kaudal_app/domain/entities/installment.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  test('PasswordHasher genera hashes distintos con sal y valida correctamente', () {
    final hash1 = PasswordHasher.hashPassword('Kaudal2026!');
    final hash2 = PasswordHasher.hashPassword('Kaudal2026!');

    expect(hash1, isNot('Kaudal2026!'));
    expect(hash1, isNot(hash2));
    expect(PasswordHasher.verifyPassword('Kaudal2026!', hash1), isTrue);
    expect(PasswordHasher.verifyPassword('Incorrecta', hash1), isFalse);
  });

  test('SqliteFinanceRepository persiste usuario, deudas, cuotas y abonos parciales', () async {
    final db = KaudalDatabase.forTesting(inMemoryDatabasePath);
    final repo = SqliteFinanceRepository(database: db);

    final user = await repo.registerUser(
      fullName: 'Andrés Silva',
      email: 'andres@kaudal.ve',
      password: 'miPassword123',
    );

    final logged = await repo.authenticateUser(
      email: 'ANDRES@KAUDAL.VE',
      password: 'miPassword123',
    );
    expect(logged, isNotNull);
    expect(logged!.id, user.id);

    final wrongLogin = await repo.authenticateUser(
      email: 'andres@kaudal.ve',
      password: 'wrong',
    );
    expect(wrongLogin, isNull);

    // Crear deuda de $120 en 3 cuotas quincenales
    final now = DateTime(2026, 6, 1);
    final drafts = InstallmentCalculator.generate(
      totalAmount: 120.0,
      count: 3,
      frequency: InstallmentFrequency.biweekly,
      startDate: now,
    );

    final debt = Debt(
      id: 'debt_1',
      userId: user.id,
      direction: DebtDirection.payable,
      title: 'Compra equipo',
      counterparty: 'Tienda Tech',
      totalAmount: 120.0,
      paidAmount: 0.0,
      currency: 'USD',
      fxRateToUsd: 1.0,
      frequency: InstallmentFrequency.biweekly,
      installmentCount: 3,
      startDate: now,
      notes: '',
      status: 'active',
      createdAt: now,
      updatedAt: now,
    );

    final installments = drafts
        .map(
          (d) => Installment(
            id: 'inst_${d.number}',
            debtId: debt.id,
            userId: user.id,
            installmentNumber: d.number,
            dueDate: d.dueDate,
            amount: d.amount,
            paidAmount: 0.0,
            isPaid: false,
          ),
        )
        .toList();

    await repo.createDebtWithInstallments(
      debt: debt,
      installments: installments,
    );

    // Registrar abono parcial de $50 (cubre cuota #1 de $40 y abona $10 a cuota #2)
    await repo.recordDebtPayment(
      userId: user.id,
      debtId: debt.id,
      amount: 50.0,
      fxRateToUsd: 1.0,
      note: 'Primer abono',
    );

    final updatedDebts = await repo.getDebts(user.id);
    final updatedInsts = await repo.getInstallmentsForUser(user.id);

    expect(updatedDebts.first.paidAmount, 50.0);
    expect(updatedDebts.first.remainingAmount, 70.0);
    expect(updatedDebts.first.isSettled, isFalse);

    expect(updatedInsts[0].isPaid, isTrue);
    expect(updatedInsts[0].paidAmount, 40.0);
    expect(updatedInsts[1].isPaid, isFalse);
    expect(updatedInsts[1].paidAmount, 10.0);
    expect(updatedInsts[2].paidAmount, 0.0);

    await db.close();
  });
}
