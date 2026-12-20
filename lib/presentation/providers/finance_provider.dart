import 'package:flutter/material.dart';

import '../../core/services/ant_expense_analyzer.dart';
import '../../core/services/backup_exporter.dart';
import '../../core/services/currency_converter.dart';
import '../../core/services/id_generator.dart';
import '../../core/services/installment_calculator.dart';
import '../../data/local/session_storage.dart';
import '../../data/repositories/sqlite_finance_repository.dart';
import '../../domain/entities/debt.dart';
import '../../domain/entities/debt_payment.dart';
import '../../domain/entities/finance_transaction.dart';
import '../../domain/entities/fx_rate.dart';
import '../../domain/entities/installment.dart';
import '../../domain/entities/savings_pocket.dart';
import '../../domain/entities/user_account.dart';
import '../../domain/repositories/finance_repository.dart';

class AccountBalanceSummary {
  const AccountBalanceSummary({
    required this.accountName,
    required this.currency,
    required this.nativeBalance,
    required this.usdEquivalent,
  });

  final String accountName;
  final String currency;
  final double nativeBalance;
  final double usdEquivalent;
}

class FinanceProvider extends ChangeNotifier {
  FinanceProvider({
    FinanceRepository? repository,
    SessionStorage? sessionStorage,
  })  : _repository = repository ?? SqliteFinanceRepository(),
        _sessionStorage = sessionStorage ?? SessionStorage();

  final FinanceRepository _repository;
  final SessionStorage _sessionStorage;

  bool _isBootstrapping = true;
  bool _isLoading = false;
  String? _errorMessage;

  UserAccount? _currentUser;
  String _displayCurrency = 'USD';
  bool _hideBalance = false;
  ThemeMode _themeMode = ThemeMode.light;

  FxRateSnapshot _fxRates = FxRateSnapshot.defaults;
  List<FxRate> _fxHistory = const [];
  List<FinanceTransaction> _transactions = const [];
  List<Debt> _debts = const [];
  List<Installment> _installments = const [];
  List<DebtPayment> _debtPayments = const [];
  List<SavingsPocket> _pockets = const [];

  // Getters básicos
  bool get isBootstrapping => _isBootstrapping;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  UserAccount? get currentUser => _currentUser;
  bool get isAuthenticated => _currentUser != null;
  String get displayCurrency => _displayCurrency;
  bool get hideBalance => _hideBalance;
  ThemeMode get themeMode => _themeMode;
  bool get isDarkMode => _themeMode == ThemeMode.dark;

  FxRateSnapshot get fxRates => _fxRates;
  List<FxRate> get fxHistory => _fxHistory;
  List<FinanceTransaction> get transactions => _transactions;
  List<Debt> get debts => _debts;
  List<Installment> get installments => _installments;
  List<DebtPayment> get debtPayments => _debtPayments;
  List<SavingsPocket> get pockets => _pockets;

  void clearError() {
    if (_errorMessage != null) {
      _errorMessage = null;
      notifyListeners();
    }
  }

  /// Inicializa sesión persistente y carga datos offline desde SQLite.
  Future<void> bootstrap() async {
    _isBootstrapping = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _hideBalance = await _sessionStorage.getHideBalance();
      _displayCurrency = await _sessionStorage.getDisplayCurrency();
      _themeMode = await _sessionStorage.getThemeMode();
      final userId = await _sessionStorage.getActiveUserId();

      if (userId != null) {
        final user = await _repository.getUserById(userId);
        if (user != null) {
          _currentUser = user;
          _displayCurrency = user.preferredCurrency;
          await _loadUserData(user.id);
        } else {
          await _sessionStorage.clearActiveUserId();
        }
      }
    } catch (e) {
      _errorMessage = 'No se pudo inicializar Kaudal: $e';
    } finally {
      _isBootstrapping = false;
      notifyListeners();
    }
  }

  Future<bool> register({
    required String fullName,
    required String email,
    required String password,
  }) async {
    _setBusy(true);
    try {
      final user = await _repository.registerUser(
        fullName: fullName,
        email: email,
        password: password,
      );
      _currentUser = user;
      _displayCurrency = user.preferredCurrency;
      await _sessionStorage.saveActiveUserId(user.id);
      await _sessionStorage.setDisplayCurrency(_displayCurrency);
      await _loadUserData(user.id);
      _setBusy(false);
      return true;
    } on AuthException catch (e) {
      _errorMessage = e.message;
      _setBusy(false);
      return false;
    } catch (e) {
      _errorMessage = 'No se pudo crear tu cuenta: $e';
      _setBusy(false);
      return false;
    }
  }

  Future<bool> login({
    required String email,
    required String password,
  }) async {
    _setBusy(true);
    try {
      final user = await _repository.authenticateUser(
        email: email,
        password: password,
      );
      if (user == null) {
        _errorMessage = 'Correo o contraseña incorrectos.';
        _setBusy(false);
        return false;
      }
      _currentUser = user;
      _displayCurrency = user.preferredCurrency;
      await _sessionStorage.saveActiveUserId(user.id);
      await _sessionStorage.setDisplayCurrency(_displayCurrency);
      await _loadUserData(user.id);
      _setBusy(false);
      return true;
    } catch (e) {
      _errorMessage = 'Error al iniciar sesión: $e';
      _setBusy(false);
      return false;
    }
  }

  Future<void> logout() async {
    await _sessionStorage.clearActiveUserId();
    _currentUser = null;
    _transactions = const [];
    _debts = const [];
    _installments = const [];
    _debtPayments = const [];
    _pockets = const [];
    _fxHistory = const [];
    _fxRates = FxRateSnapshot.defaults;
    _errorMessage = null;
    notifyListeners();
  }

  Future<void> refreshAll() async {
    final user = _currentUser;
    if (user == null) return;
    _setBusy(true);
    try {
      await _loadUserData(user.id);
    } catch (e) {
      _errorMessage = 'Error al actualizar datos: $e';
    } finally {
      _setBusy(false);
    }
  }

  Future<void> _loadUserData(String userId) async {
    final results = await Future.wait([
      _repository.getLatestFxSnapshot(userId),
      _repository.getFxRates(userId),
      _repository.getTransactions(userId),
      _repository.getDebts(userId),
      _repository.getInstallmentsForUser(userId),
      _repository.getDebtPaymentsForUser(userId),
      _repository.getPockets(userId),
    ]);

    _fxRates = results[0] as FxRateSnapshot;
    _fxHistory = results[1] as List<FxRate>;
    _transactions = results[2] as List<FinanceTransaction>;
    _debts = results[3] as List<Debt>;
    _installments = results[4] as List<Installment>;
    _debtPayments = results[5] as List<DebtPayment>;
    _pockets = results[6] as List<SavingsPocket>;
  }

  Future<void> setDisplayCurrency(String currency) async {
    final normalized = currency.toUpperCase();
    if (_displayCurrency == normalized) return;
    _displayCurrency = normalized;
    notifyListeners();
    await _sessionStorage.setDisplayCurrency(normalized);
    final user = _currentUser;
    if (user != null) {
      _currentUser = user.copyWith(preferredCurrency: normalized);
      await _repository.updateUserPreferences(
        userId: user.id,
        preferredCurrency: normalized,
      );
    }
  }

  Future<void> toggleHideBalance() async {
    _hideBalance = !_hideBalance;
    notifyListeners();
    await _sessionStorage.setHideBalance(_hideBalance);
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    if (_themeMode == mode) return;
    _themeMode = mode;
    notifyListeners();
    await _sessionStorage.setThemeMode(mode);
  }

  Future<void> toggleDarkMode(bool enabled) async {
    await setThemeMode(enabled ? ThemeMode.dark : ThemeMode.light);
  }

  Future<void> updateAntThreshold(double thresholdUsd) async {
    final user = _currentUser;
    if (user == null || thresholdUsd <= 0) return;
    _currentUser = user.copyWith(antExpenseThresholdUsd: thresholdUsd);
    notifyListeners();
    await _repository.updateUserPreferences(
      userId: user.id,
      antExpenseThresholdUsd: thresholdUsd,
    );
  }

  Future<void> updateUserName(String newName) async {
    final user = _currentUser;
    if (user == null || newName.trim().length < 2) return;
    _currentUser = user.copyWith(fullName: newName.trim());
    notifyListeners();
    await _repository.updateUserPreferences(
      userId: user.id,
      fullName: newName.trim(),
    );
  }

  // ---------------------------------------------------------------------------
  // TASAS DE CAMBIO (FX)
  // ---------------------------------------------------------------------------
  Future<void> saveFxRate({
    required String baseCurrency,
    required double vesPerUnit,
    String sourceLabel = 'Manual',
  }) async {
    final user = _currentUser;
    if (user == null || vesPerUnit <= 0) return;

    await _repository.saveFxRate(
      userId: user.id,
      baseCurrency: baseCurrency,
      quoteCurrency: 'VES',
      rate: vesPerUnit,
      sourceLabel: sourceLabel,
    );
    _fxRates = await _repository.getLatestFxSnapshot(user.id);
    _fxHistory = await _repository.getFxRates(user.id);
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // MOVIMIENTOS (INGRESOS / GASTOS)
  // ---------------------------------------------------------------------------
  Future<void> saveTransaction({
    String? id,
    required TransactionType type,
    required double amount,
    required String currency,
    required String category,
    required String accountName,
    required String note,
    required DateTime occurredAt,
    bool? manualAntFlag,
    double? customVesPerUsdRate,
    String? relatedDebtId,
    String? relatedPocketId,
  }) async {
    final user = _currentUser;
    if (user == null) return;

    final effectiveRates = customVesPerUsdRate != null && customVesPerUsdRate > 0
        ? _fxRates.copyWith(usdToVes: customVesPerUsdRate)
        : _fxRates;

    final code = currency.toUpperCase();
    final rateToUsd = CurrencyConverter.rateToUsd(code, effectiveRates);
    final amountUsd = CurrencyConverter.toUsd(amount, code, effectiveRates);
    final autoAnt = type == TransactionType.expense &&
        relatedDebtId == null &&
        relatedPocketId == null &&
        amountUsd <= user.antExpenseThresholdUsd;

    final now = DateTime.now();
    FinanceTransaction? existing;
    if (id != null) {
      for (final tx in _transactions) {
        if (tx.id == id) {
          existing = tx;
          break;
        }
      }
    }

    final tx = FinanceTransaction(
      id: id ?? IdGenerator.nextId('tx'),
      userId: user.id,
      type: type,
      amount: amount,
      currency: code,
      fxRateToUsd: rateToUsd,
      fxRateVesPerUsd: effectiveRates.usdToVes,
      amountUsd: amountUsd,
      category: category,
      accountName: accountName,
      note: note.trim(),
      occurredAt: occurredAt,
      isAntExpense: manualAntFlag ?? autoAnt,
      relatedDebtId: relatedDebtId,
      relatedPocketId: relatedPocketId,
      createdAt: existing?.createdAt ?? now,
      updatedAt: now,
    );

    await _repository.upsertTransaction(tx);
    _transactions = await _repository.getTransactions(user.id);
    notifyListeners();
  }

  Future<void> deleteTransaction(String transactionId) async {
    final user = _currentUser;
    if (user == null) return;
    await _repository.deleteTransaction(user.id, transactionId);
    _transactions = await _repository.getTransactions(user.id);
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // DEUDAS, CUOTAS Y ABONOS PARCIALES
  // ---------------------------------------------------------------------------
  Future<void> createDebt({
    required DebtDirection direction,
    required String title,
    required String counterparty,
    required double totalAmount,
    required String currency,
    required InstallmentFrequency frequency,
    required DateTime startDate,
    required List<InstallmentDraft> drafts,
    String notes = '',
  }) async {
    final user = _currentUser;
    if (user == null) return;

    final now = DateTime.now();
    final debtId = IdGenerator.nextId('debt');
    final code = currency.toUpperCase();
    final rateToUsd = CurrencyConverter.rateToUsd(code, _fxRates);

    final debt = Debt(
      id: debtId,
      userId: user.id,
      direction: direction,
      title: title.trim(),
      counterparty: counterparty.trim(),
      totalAmount: totalAmount,
      paidAmount: 0.0,
      currency: code,
      fxRateToUsd: rateToUsd,
      frequency: frequency,
      installmentCount: drafts.length,
      startDate: startDate,
      notes: notes.trim(),
      status: 'active',
      createdAt: now,
      updatedAt: now,
    );

    final installments = drafts
        .map(
          (d) => Installment(
            id: IdGenerator.nextId('inst'),
            debtId: debtId,
            userId: user.id,
            installmentNumber: d.number,
            dueDate: d.dueDate,
            amount: d.amount,
            paidAmount: 0.0,
            isPaid: false,
          ),
        )
        .toList();

    await _repository.createDebtWithInstallments(
      debt: debt,
      installments: installments,
    );

    await _reloadDebts(user.id);
  }

  Future<void> updateInstallmentDueDate({
    required String installmentId,
    required DateTime newDueDate,
  }) async {
    final user = _currentUser;
    if (user == null) return;
    await _repository.updateInstallmentDueDate(
      userId: user.id,
      installmentId: installmentId,
      newDueDate: newDueDate,
    );
    _installments = await _repository.getInstallmentsForUser(user.id);
    notifyListeners();
  }

  Future<void> toggleInstallmentPaid({
    required Debt debt,
    required Installment installment,
    required bool isPaid,
    bool registerAsTransaction = false,
  }) async {
    final user = _currentUser;
    if (user == null) return;

    final pendingAmount = installment.remainingAmount;
    await _repository.toggleInstallmentPaid(
      userId: user.id,
      debtId: debt.id,
      installmentId: installment.id,
      isPaid: isPaid,
    );

    if (isPaid && registerAsTransaction && pendingAmount > 0.005) {
      await saveTransaction(
        type: debt.direction == DebtDirection.payable
            ? TransactionType.expense
            : TransactionType.income,
        amount: pendingAmount,
        currency: debt.currency,
        category: debt.direction == DebtDirection.payable
            ? 'Deudas y Cuotas'
            : 'Cobro de deuda',
        accountName: 'Efectivo',
        note: '${debt.title} · Cuota #${installment.installmentNumber}',
        occurredAt: DateTime.now(),
        manualAntFlag: false,
        relatedDebtId: debt.id,
      );
    }

    await _reloadDebts(user.id);
  }

  Future<void> recordPartialPayment({
    required Debt debt,
    required double amount,
    String? installmentId,
    String note = '',
    bool registerAsTransaction = true,
  }) async {
    final user = _currentUser;
    if (user == null || amount <= 0) return;

    final rateToUsd = CurrencyConverter.rateToUsd(debt.currency, _fxRates);
    final effectiveAmount =
        amount > debt.remainingAmount ? debt.remainingAmount : amount;

    await _repository.recordDebtPayment(
      userId: user.id,
      debtId: debt.id,
      amount: effectiveAmount,
      fxRateToUsd: rateToUsd,
      installmentId: installmentId,
      note: note,
    );

    if (registerAsTransaction && effectiveAmount > 0.005) {
      await saveTransaction(
        type: debt.direction == DebtDirection.payable
            ? TransactionType.expense
            : TransactionType.income,
        amount: effectiveAmount,
        currency: debt.currency,
        category: debt.direction == DebtDirection.payable
            ? 'Deudas y Cuotas'
            : 'Cobro de deuda',
        accountName: 'Efectivo',
        note: note.trim().isEmpty
            ? 'Abono: ${debt.title} (${debt.counterparty})'
            : '${debt.title} · ${note.trim()}',
        occurredAt: DateTime.now(),
        manualAntFlag: false,
        relatedDebtId: debt.id,
      );
    }

    await _reloadDebts(user.id);
  }

  Future<void> deleteDebt(String debtId) async {
    final user = _currentUser;
    if (user == null) return;
    await _repository.deleteDebt(user.id, debtId);
    await _reloadDebts(user.id);
  }

  Future<void> _reloadDebts(String userId) async {
    final results = await Future.wait([
      _repository.getDebts(userId),
      _repository.getInstallmentsForUser(userId),
      _repository.getDebtPaymentsForUser(userId),
    ]);
    _debts = results[0] as List<Debt>;
    _installments = results[1] as List<Installment>;
    _debtPayments = results[2] as List<DebtPayment>;
    notifyListeners();
  }

  List<Installment> installmentsForDebt(String debtId) {
    return _installments.where((i) => i.debtId == debtId).toList()
      ..sort((a, b) => a.installmentNumber.compareTo(b.installmentNumber));
  }

  List<DebtPayment> paymentsForDebt(String debtId) {
    return _debtPayments.where((p) => p.debtId == debtId).toList();
  }

  // ---------------------------------------------------------------------------
  // BOLSILLOS DE AHORRO
  // ---------------------------------------------------------------------------
  Future<void> savePocket({
    String? id,
    required String name,
    required double targetAmount,
    required double currentAmount,
    required String currency,
    required String colorHex,
    required String iconName,
    DateTime? targetDate,
  }) async {
    final user = _currentUser;
    if (user == null) return;

    final now = DateTime.now();
    SavingsPocket? existing;
    if (id != null) {
      for (final p in _pockets) {
        if (p.id == id) {
          existing = p;
          break;
        }
      }
    }

    final pocket = SavingsPocket(
      id: id ?? IdGenerator.nextId('pck'),
      userId: user.id,
      name: name.trim(),
      targetAmount: targetAmount,
      currentAmount: currentAmount,
      currency: currency.toUpperCase(),
      colorHex: colorHex,
      iconName: iconName,
      targetDate: targetDate,
      createdAt: existing?.createdAt ?? now,
      updatedAt: now,
    );

    await _repository.upsertPocket(pocket);
    _pockets = await _repository.getPockets(user.id);
    notifyListeners();
  }

  Future<void> adjustPocket({
    required SavingsPocket pocket,
    required double deltaAmount,
    bool registerAsTransaction = false,
  }) async {
    final user = _currentUser;
    if (user == null || deltaAmount == 0) return;

    await _repository.adjustPocketBalance(
      userId: user.id,
      pocketId: pocket.id,
      deltaAmount: deltaAmount,
    );

    if (registerAsTransaction) {
      await saveTransaction(
        type: deltaAmount > 0 ? TransactionType.expense : TransactionType.income,
        amount: deltaAmount.abs(),
        currency: pocket.currency,
        category: deltaAmount > 0 ? 'Ahorro / Bolsillo' : 'Otros ingresos',
        accountName: 'Efectivo',
        note: deltaAmount > 0
            ? 'Aporte a bolsillo: ${pocket.name}'
            : 'Retiro de bolsillo: ${pocket.name}',
        occurredAt: DateTime.now(),
        manualAntFlag: false,
        relatedPocketId: pocket.id,
      );
    }

    _pockets = await _repository.getPockets(user.id);
    notifyListeners();
  }

  Future<void> deletePocket(String pocketId) async {
    final user = _currentUser;
    if (user == null) return;
    await _repository.deletePocket(user.id, pocketId);
    _pockets = await _repository.getPockets(user.id);
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // EXPORTACIÓN LOCAL (CSV / JSON)
  // ---------------------------------------------------------------------------
  Future<ExportResult> exportCsvLocally() async {
    final csv = BackupExporter.buildTransactionsAndDebtsCsv(
      transactions: _transactions,
      debts: _debts,
      installments: _installments,
    );
    return BackupExporter.writeExportFile(
      content: csv,
      extension: 'csv',
      prefix: 'kaudal_movimientos_deudas',
    );
  }

  Future<ExportResult> exportJsonLocally() async {
    final user = _currentUser;
    if (user == null) {
      throw StateError('Debes iniciar sesión para exportar.');
    }
    final payload = await _repository.buildExportPayload(user.id);
    final jsonText = BackupExporter.buildJsonBackup(payload);
    return BackupExporter.writeExportFile(
      content: jsonText,
      extension: 'json',
      prefix: 'kaudal_respaldo',
    );
  }

  // ---------------------------------------------------------------------------
  // MÉTRICAS DERIVADAS (MULTIMONEDA, BALANCES, MES, RADAR HORMIGA)
  // ---------------------------------------------------------------------------

  /// Saldo nativo exacto acumulado en una moneda (`USD`, `VES`, `USDT`).
  double nativeBalanceForCurrency(String currency) {
    final code = currency.toUpperCase();
    double total = 0.0;
    for (final tx in _transactions) {
      if (tx.currency.toUpperCase() != code) continue;
      total += tx.isIncome ? tx.amount : -tx.amount;
    }
    return total;
  }

  /// Balance total en USD convirtiendo cada saldo nativo con las tasas actuales.
  double get totalBalanceUsd {
    final usd = nativeBalanceForCurrency('USD');
    final vesInUsd =
        CurrencyConverter.toUsd(nativeBalanceForCurrency('VES'), 'VES', _fxRates);
    final usdtInUsd = CurrencyConverter.toUsd(
      nativeBalanceForCurrency('USDT'),
      'USDT',
      _fxRates,
    );
    return usd + vesInUsd + usdtInUsd;
  }

  /// Balance total mostrado en la moneda activa seleccionada en el pill (`USD`/`VES`/`USDT`).
  double get totalBalanceInDisplayCurrency {
    return CurrencyConverter.fromUsd(totalBalanceUsd, _displayCurrency, _fxRates);
  }

  double convertUsdToDisplay(double amountUsd) {
    return CurrencyConverter.fromUsd(amountUsd, _displayCurrency, _fxRates);
  }

  double monthlyIncomeUsd(DateTime month) {
    double sum = 0.0;
    for (final tx in _transactions) {
      if (tx.isIncome &&
          tx.occurredAt.year == month.year &&
          tx.occurredAt.month == month.month) {
        sum += tx.amountUsd;
      }
    }
    return sum;
  }

  double monthlyExpenseUsd(DateTime month) {
    double sum = 0.0;
    for (final tx in _transactions) {
      if (tx.isExpense &&
          tx.occurredAt.year == month.year &&
          tx.occurredAt.month == month.month) {
        sum += tx.amountUsd;
      }
    }
    return sum;
  }

  double monthlyNetUsd(DateTime month) =>
      monthlyIncomeUsd(month) - monthlyExpenseUsd(month);

  /// Variación neta del mes actual respecto al mes anterior (en moneda activa).
  double get deltaVsLastMonthDisplay {
    final now = DateTime.now();
    final thisMonth = DateTime(now.year, now.month);
    final prevMonth = DateTime(now.year, now.month - 1);
    final deltaUsd = monthlyNetUsd(thisMonth) - monthlyNetUsd(prevMonth);
    return CurrencyConverter.fromUsd(deltaUsd, _displayCurrency, _fxRates);
  }

  /// Serie para el mini gráfico sparkline en el Hero de Inicio (últimos 7 días).
  List<double> get balanceSparklinePoints {
    final now = DateTime.now();
    final points = <double>[];
    for (int i = 6; i >= 0; i--) {
      final dayEnd = DateTime(now.year, now.month, now.day - i, 23, 59, 59);
      double cumulative = 0.0;
      for (final tx in _transactions) {
        if (!tx.occurredAt.isAfter(dayEnd)) {
          cumulative += tx.isIncome ? tx.amountUsd : -tx.amountUsd;
        }
      }
      points.add(cumulative);
    }
    return points;
  }

  /// Resumen de cuentas agrupadas por (cuenta + moneda) para la pantalla Cuentas estilo Rial.
  List<AccountBalanceSummary> get accountSummaries {
    final map = <String, double>{};
    for (final tx in _transactions) {
      final key = '${tx.accountName}::${tx.currency.toUpperCase()}';
      final delta = tx.isIncome ? tx.amount : -tx.amount;
      map[key] = (map[key] ?? 0.0) + delta;
    }

    // Garantiza cuentas base visibles incluso sin movimientos (como en Rial: Efectivo USD / Efectivo Bs)
    map.putIfAbsent('Efectivo::USD', () => 0.0);
    map.putIfAbsent('Efectivo::VES', () => 0.0);
    map.putIfAbsent('Binance::USDT', () => 0.0);

    final list = map.entries.map((entry) {
      final parts = entry.key.split('::');
      final account = parts[0];
      final currency = parts[1];
      final native = entry.value;
      return AccountBalanceSummary(
        accountName: account,
        currency: currency,
        nativeBalance: native,
        usdEquivalent: CurrencyConverter.toUsd(native, currency, _fxRates),
      );
    }).toList();

    list.sort((a, b) => b.usdEquivalent.abs().compareTo(a.usdEquivalent.abs()));
    return list;
  }

  double get totalPayablesUsd => _debts
      .where((d) => d.direction == DebtDirection.payable && !d.isSettled)
      .fold(0.0, (acc, d) => acc + d.remainingAmountUsd);

  double get totalReceivablesUsd => _debts
      .where((d) => d.direction == DebtDirection.receivable && !d.isSettled)
      .fold(0.0, (acc, d) => acc + d.remainingAmountUsd);

  List<Installment> get upcomingInstallments {
    final pending = _installments.where((i) => !i.isPaid).toList()
      ..sort((a, b) => a.dueDate.compareTo(b.dueDate));
    return pending.take(5).toList();
  }

  AntExpenseReport antReport({required int windowDays}) {
    return AntExpenseAnalyzer.analyze(
      transactions: _transactions,
      windowDays: windowDays,
      thresholdUsd: _currentUser?.antExpenseThresholdUsd ?? 10.0,
    );
  }

  void _setBusy(bool value) {
    _isLoading = value;
    if (value) _errorMessage = null;
    notifyListeners();
  }
}
