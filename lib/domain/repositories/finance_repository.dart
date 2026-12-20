import '../entities/debt.dart';
import '../entities/debt_payment.dart';
import '../entities/finance_transaction.dart';
import '../entities/fx_rate.dart';
import '../entities/installment.dart';
import '../entities/savings_pocket.dart';
import '../entities/user_account.dart';

abstract class FinanceRepository {
  // Usuarios y autenticación local
  Future<UserAccount> registerUser({
    required String fullName,
    required String email,
    required String password,
  });

  Future<UserAccount?> authenticateUser({
    required String email,
    required String password,
  });

  Future<UserAccount?> getUserById(String userId);

  Future<void> updateUserPreferences({
    required String userId,
    String? fullName,
    String? preferredCurrency,
    double? antExpenseThresholdUsd,
  });

  // Tasas de cambio (FX)
  Future<List<FxRate>> getFxRates(String userId);
  Future<FxRateSnapshot> getLatestFxSnapshot(String userId);
  Future<FxRate> saveFxRate({
    required String userId,
    required String baseCurrency,
    required String quoteCurrency,
    required double rate,
    required String sourceLabel,
  });

  // Movimientos (Ingresos / Gastos)
  Future<List<FinanceTransaction>> getTransactions(String userId);
  Future<void> upsertTransaction(FinanceTransaction transaction);
  Future<void> deleteTransaction(String userId, String transactionId);

  // Deudas, cuentas por cobrar/pagar, cuotas y abonos parciales
  Future<List<Debt>> getDebts(String userId);
  Future<List<Installment>> getInstallmentsForUser(String userId);
  Future<List<DebtPayment>> getDebtPaymentsForUser(String userId);

  Future<void> createDebtWithInstallments({
    required Debt debt,
    required List<Installment> installments,
  });

  Future<void> updateInstallmentDueDate({
    required String userId,
    required String installmentId,
    required DateTime newDueDate,
  });

  Future<void> toggleInstallmentPaid({
    required String userId,
    required String debtId,
    required String installmentId,
    required bool isPaid,
  });

  Future<void> recordDebtPayment({
    required String userId,
    required String debtId,
    required double amount,
    required double fxRateToUsd,
    String? installmentId,
    String note = '',
  });

  Future<void> deleteDebt(String userId, String debtId);

  // Bolsillos de ahorro
  Future<List<SavingsPocket>> getPockets(String userId);
  Future<void> upsertPocket(SavingsPocket pocket);
  Future<void> adjustPocketBalance({
    required String userId,
    required String pocketId,
    required double deltaAmount,
  });
  Future<void> deletePocket(String userId, String pocketId);

  // Respaldo estructurado completo
  Future<Map<String, dynamic>> buildExportPayload(String userId);
}
