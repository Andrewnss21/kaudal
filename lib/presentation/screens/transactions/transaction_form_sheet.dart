import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/categories.dart';
import '../../../core/services/currency_converter.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/kaudal_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/validators.dart';
import '../../../domain/entities/finance_transaction.dart';
import '../../../domain/entities/fx_rate.dart';
import '../../providers/finance_provider.dart';
import '../../widgets/magpie_widgets.dart';
import '../../widgets/tactile_keypad_button.dart';

/// Abre el flujo completo de registro/edición estilo Magpie:
/// 1) Ingreso de monto con visor aislado + teclado numérico ligero sin lag.
/// 2) Pantalla de confirmación tipo recibo/resumen.
/// 3) Pantalla de éxito animada.
Future<void> showTransactionFormSheet(
  BuildContext context, {
  FinanceTransaction? existing,
  TransactionType initialType = TransactionType.expense,
  double? initialAmount,
  String? initialCurrency,
}) {
  return Navigator.of(context).push<void>(
    MaterialPageRoute<void>(
      builder: (_) => TransactionFlowScreen(
        existing: existing,
        initialType: existing?.type ?? initialType,
        initialAmount: initialAmount,
        initialCurrency: initialCurrency,
      ),
    ),
  );
}

enum _FlowStep { amount, confirmation, success }

class TransactionFlowScreen extends StatefulWidget {
  const TransactionFlowScreen({
    super.key,
    this.existing,
    required this.initialType,
    this.initialAmount,
    this.initialCurrency,
  });

  final FinanceTransaction? existing;
  final TransactionType initialType;
  final double? initialAmount;
  final String? initialCurrency;

  @override
  State<TransactionFlowScreen> createState() => _TransactionFlowScreenState();
}

class _TransactionFlowScreenState extends State<TransactionFlowScreen> {
  _FlowStep _step = _FlowStep.amount;

  late final ValueNotifier<String> _expressionNotifier;
  late final ValueNotifier<bool> _canContinueNotifier;
  late TransactionType _type;
  late String _currency;
  late String _category;
  late String _account;
  late DateTime _occurredAt;
  late double _vesPerUsdRate;
  late String _note;
  late bool _manualAnt;
  bool _isSaving = false;

  double _savedAmount = 0.0;

  @override
  void initState() {
    super.initState();
    final provider = context.read<FinanceProvider>();
    final ex = widget.existing;
    _type = ex?.type ?? widget.initialType;
    _currency =
        (ex?.currency ?? widget.initialCurrency ?? provider.displayCurrency)
            .toUpperCase();
    _category = ex?.category ??
        (_type == TransactionType.income
            ? KaudalCategories.incomeCategories.first.name
            : KaudalCategories.expenseCategories.first.name);
    _account = ex?.accountName ?? 'Efectivo';
    _occurredAt = ex?.occurredAt ?? DateTime.now();
    _vesPerUsdRate = ex?.fxRateVesPerUsd ?? provider.fxRates.usdToVes;
    _note = ex?.note ?? '';
    _manualAnt = ex?.isAntExpense ?? false;

    final startAmt = ex?.amount ?? widget.initialAmount;
    final initialExpr = (startAmt != null && startAmt > 0)
        ? (startAmt == startAmt.roundToDouble()
            ? startAmt.toStringAsFixed(0)
            : startAmt.toStringAsFixed(2))
        : '0';
    _expressionNotifier = ValueNotifier<String>(initialExpr);
    _canContinueNotifier = ValueNotifier<bool>(_evaluate(initialExpr) > 0);
  }

  @override
  void dispose() {
    _expressionNotifier.dispose();
    _canContinueNotifier.dispose();
    super.dispose();
  }

  double _evaluate(String raw) {
    final clean = raw.replaceAll(',', '.').trim();
    if (clean.isEmpty) return 0.0;
    return _evalMath(clean) ?? 0.0;
  }

  double get _evaluatedAmount => _evaluate(_expressionNotifier.value);

  void _setExpression(String next) {
    if (_expressionNotifier.value == next) return;
    _expressionNotifier.value = next;
    final canContinue = _evaluate(next) > 0;
    if (_canContinueNotifier.value != canContinue) {
      _canContinueNotifier.value = canContinue;
    }
  }

  void _onTypeChanged(TransactionType next) {
    if (_type == next) return;
    unawaited(HapticFeedback.selectionClick());
    setState(() {
      _type = next;
      final list = next == TransactionType.income
          ? KaudalCategories.incomeCategories
          : KaudalCategories.expenseCategories;
      _category = list.first.name;
      if (next == TransactionType.income) _manualAnt = false;
    });
  }

  /// Actualiza únicamente el visor mediante `_expressionNotifier` sin reconstruir
  /// el teclado, los botones ni el árbol de pantalla.
  void _onKeyTap(String key) {
    final expr = _expressionNotifier.value;

    if (key == '⌫') {
      _setExpression(
        expr.length <= 1 ? '0' : expr.substring(0, expr.length - 1),
      );
      return;
    }
    if (key == '=') {
      final v = _evaluate(expr);
      _setExpression(
        v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(2),
      );
      return;
    }

    const ops = {'+', '-', '×', '÷'};
    if (ops.contains(key)) {
      if (expr.isEmpty) return;
      final last = expr[expr.length - 1];
      if (ops.contains(last)) {
        _setExpression(expr.substring(0, expr.length - 1) + key);
      } else {
        _setExpression(expr + key);
      }
      return;
    }

    if (key == '.') {
      final parts = expr.split(RegExp(r'[+\-×÷]'));
      if (parts.last.contains('.')) return;
      _setExpression('$expr.');
      return;
    }

    if (expr == '0') {
      _setExpression(key);
    } else if (expr.length < 16) {
      _setExpression(expr + key);
    }
  }

  Future<void> _pickDate() async {
    unawaited(HapticFeedback.selectionClick());
    final picked = await showDatePicker(
      context: context,
      initialDate: _occurredAt,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
      locale: const Locale('es', 'VE'),
    );
    if (picked != null) {
      setState(() {
        _occurredAt = DateTime(
          picked.year,
          picked.month,
          picked.day,
          _occurredAt.hour,
          _occurredAt.minute,
        );
      });
    }
  }

  Future<void> _openDetailsSheet() async {
    final noteCtrl = TextEditingController(text: _note);
    final rateCtrl = TextEditingController(
      text: _vesPerUsdRate.toStringAsFixed(2),
    );
    final categories = _type == TransactionType.income
        ? KaudalCategories.incomeCategories
        : KaudalCategories.expenseCategories;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      barrierColor: AppTheme.sheetBarrierColor,
      backgroundColor: context.kdCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(ctx).viewInsets.bottom,
              ),
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 26),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const MagpieSheetHandle(),
                    Text(
                      'Detalles del movimiento',
                      style: Theme.of(ctx).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Categoría',
                      style: Theme.of(ctx).textTheme.labelLarge,
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: categories.map((item) {
                        final selected = item.name == _category;
                        return ChoiceChip(
                          selected: selected,
                          label: Text(item.name),
                          avatar: Icon(
                            item.icon,
                            size: 16,
                            color: selected ? KaudalColors.white : item.color,
                          ),
                          onSelected: (_) {
                            setModalState(() => _category = item.name);
                            setState(() {});
                          },
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Cuenta',
                      style: Theme.of(ctx).textTheme.labelLarge,
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: KaudalCategories.accounts.map((acc) {
                        final selected = acc == _account;
                        return ChoiceChip(
                          selected: selected,
                          label: Text(acc),
                          onSelected: (_) {
                            setModalState(() => _account = acc);
                            setState(() {});
                          },
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: noteCtrl,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(
                        labelText: 'Nota o referencia',
                        hintText: 'Ej. Café, mercado semanal, pago móvil...',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: rateCtrl,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'Tasa snapshot (Bs por \$1 USD)',
                        prefixText: 'Bs ',
                      ),
                    ),
                    const SizedBox(height: 18),
                    FilledButton(
                      onPressed: () {
                        final parsedRate =
                            KaudalValidators.parseAmount(rateCtrl.text);
                        setState(() {
                          _note = noteCtrl.text.trim();
                          if (parsedRate != null && parsedRate > 0) {
                            _vesPerUsdRate = parsedRate;
                          }
                        });
                        Navigator.of(ctx).pop();
                      },
                      child: const Text('Aplicar detalles'),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    noteCtrl.dispose();
    rateCtrl.dispose();
  }

  Future<void> _confirmAndSave() async {
    final amount = _evaluatedAmount;
    if (amount <= 0) return;

    unawaited(HapticFeedback.mediumImpact());
    setState(() => _isSaving = true);
    try {
      final provider = context.read<FinanceProvider>();
      final effectiveRates = provider.fxRates.copyWith(usdToVes: _vesPerUsdRate);
      final amountUsd =
          CurrencyConverter.toUsd(amount, _currency, effectiveRates);
      final threshold = provider.currentUser?.antExpenseThresholdUsd ?? 10.0;
      final shouldBeAnt = _type == TransactionType.expense &&
          (_manualAnt || amountUsd <= threshold);

      await provider.saveTransaction(
        id: widget.existing?.id,
        type: _type,
        amount: amount,
        currency: _currency,
        category: _category,
        accountName: _account,
        note: _note,
        occurredAt: _occurredAt,
        manualAntFlag: shouldBeAnt,
        customVesPerUsdRate: _vesPerUsdRate,
        relatedDebtId: widget.existing?.relatedDebtId,
        relatedPocketId: widget.existing?.relatedPocketId,
      );

      if (mounted) {
        setState(() {
          _savedAmount = amount;
          _step = _FlowStep.success;
        });
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _deleteExisting() async {
    final ex = widget.existing;
    if (ex == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Eliminar movimiento'),
        content: const Text(
          'Esta acción eliminará el movimiento de tu historial local SQLite.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: KaudalColors.rose),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      await context.read<FinanceProvider>().deleteTransaction(ex.id);
      if (mounted) Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 210),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          child: switch (_step) {
            _FlowStep.amount => _buildAmountStep(context),
            _FlowStep.confirmation => _buildConfirmationStep(context),
            _FlowStep.success => _buildSuccessStep(context),
          },
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // PASO 1: VISOR AISLADO + TECLADO NUMÉRICO LIGERO DE CERO LAG
  // ---------------------------------------------------------------------------
  Widget _buildAmountStep(BuildContext context) {
    final baseFx = context.select<FinanceProvider, FxRateSnapshot>(
      (p) => p.fxRates,
    );
    final previewRates = baseFx.copyWith(usdToVes: _vesPerUsdRate);
    final rateLabel = KaudalFormatters.formatRate(_vesPerUsdRate, 'USD');
    final symbol = KaudalFormatters.currencySymbol(_currency);
    final cat = KaudalCategories.byName(
      _category,
      isIncome: _type == TransactionType.income,
    );

    return Column(
      key: const ValueKey('step_amount'),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 10, 18, 8),
          child: Row(
            children: [
              MagpieCircleButton(
                icon: Icons.chevron_left_rounded,
                onTap: () => Navigator.of(context).pop(),
              ),
              const Spacer(),
              MagpieSegmentedToggle<TransactionType>(
                selected: _type,
                onChanged: _onTypeChanged,
                options: const [
                  (value: TransactionType.expense, label: 'Egreso'),
                  (value: TransactionType.income, label: 'Ingreso'),
                ],
              ),
              const Spacer(),
              if (widget.existing != null)
                MagpieCircleButton(
                  icon: Icons.delete_outline_rounded,
                  tooltip: 'Eliminar',
                  onTap: _deleteExisting,
                )
              else
                const SizedBox(width: 42),
            ],
          ),
        ),

        // Zona central: selector de moneda + visor numérico en RepaintBoundary
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Wrap(
                  spacing: 8,
                  children: KaudalCategories.supportedCurrencies.map((code) {
                    final selected = _currency == code;
                    return GestureDetector(
                      onTap: () {
                        unawaited(HapticFeedback.selectionClick());
                        setState(() => _currency = code);
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 160),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: selected
                              ? KaudalColors.electricBlue
                              : context.kdCard,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: selected
                                ? KaudalColors.electricBlue
                                : context.kdBorder,
                          ),
                        ),
                        child: Text(
                          code,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: selected
                                ? KaudalColors.white
                                : context.kdTextSecondary,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 18),

                // Única zona que se repinta en cada pulsación de tecla
                RepaintBoundary(
                  child: ValueListenableBuilder<String>(
                    valueListenable: _expressionNotifier,
                    builder: (context, expr, _) {
                      final amount = _evaluate(expr);
                      final equivText = _currency == 'VES'
                          ? '≈ ${KaudalFormatters.formatMoney(CurrencyConverter.convert(amount: amount, fromCurrency: 'VES', toCurrency: 'USD', rates: previewRates), 'USD')}'
                          : '≈ ${KaudalFormatters.formatMoney(CurrencyConverter.convert(amount: amount, fromCurrency: _currency, toCurrency: 'VES', rates: previewRates), 'VES')}';
                      final amountFontSize = expr.length > 12
                          ? 34.0
                          : (expr.length > 8 ? 42.0 : 52.0);

                      return Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.baseline,
                            textBaseline: TextBaseline.alphabetic,
                            children: [
                              Text(
                                '$symbol ',
                                style: TextStyle(
                                  fontSize: 26,
                                  fontWeight: FontWeight.w700,
                                  color: context.kdTextMuted,
                                ),
                              ),
                              Flexible(
                                child: Text(
                                  expr,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: amountFontSize,
                                    fontWeight: FontWeight.w800,
                                    color: context.kdTextPrimary,
                                    letterSpacing: -1.4,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          InkWell(
                            onTap: _openDetailsSheet,
                            borderRadius: BorderRadius.circular(16),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: context.kdPrimarySoft,
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Text(
                                '$equivText · $rateLabel',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: context.isDarkMode
                                      ? KaudalColors.sky
                                      : KaudalColors.electricBlue,
                                ),
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),

        // Grid del teclado aislado en RepaintBoundary (0 rebuilds al teclear)
        RepaintBoundary(
          child: Container(
            decoration: BoxDecoration(
              color: context.kdCard,
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(28)),
              border: Border(top: BorderSide(color: context.kdBorder)),
            ),
            child: Column(
              children: [
                InkWell(
                  onTap: _openDetailsSheet,
                  borderRadius:
                      const BorderRadius.vertical(top: Radius.circular(28)),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 14, 20, 12),
                    child: Row(
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: cat.color.withValues(alpha: 0.14),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(cat.icon, color: cat.color, size: 18),
                        ),
                        const SizedBox(width: 11),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _category,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: context.kdTextPrimary,
                                ),
                              ),
                              Text(
                                _note.isNotEmpty
                                    ? '$_account · $_note'
                                    : '$_account · Toca para editar nota/categoría',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: context.kdTextSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Icon(
                          Icons.tune_rounded,
                          size: 18,
                          color: context.kdTextMuted,
                        ),
                      ],
                    ),
                  ),
                ),
                const Divider(),

                // Operadores ligeros
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 2),
                  child: Row(
                    children: [
                      for (final op in const ['+', '-', '×', '÷', '='])
                        Expanded(
                          child: TactileKeypadButton(
                            height: 40,
                            borderRadius: 14,
                            onPressed: () => _onKeyTap(op),
                            child: Text(
                              op,
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: context.kdTextSecondary,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),

                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: Column(
                    children: [
                      _MagpieKeyRow(
                        keys: const ['1', '2', '3'],
                        onTap: _onKeyTap,
                      ),
                      _MagpieKeyRow(
                        keys: const ['4', '5', '6'],
                        onTap: _onKeyTap,
                      ),
                      _MagpieKeyRow(
                        keys: const ['7', '8', '9'],
                        onTap: _onKeyTap,
                      ),
                      _MagpieKeyRow(
                        keys: const ['.', '0', '⌫'],
                        onTap: _onKeyTap,
                      ),
                    ],
                  ),
                ),

                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 8, 18, 16),
                  child: Row(
                    children: [
                      TactileKeypadButton(
                        height: 52,
                        borderRadius: 26,
                        backgroundColor: context.kdSurfaceMuted,
                        onPressed: _pickDate,
                        child: SizedBox(
                          width: 52,
                          child: Icon(
                            Icons.calendar_today_rounded,
                            size: 19,
                            color: context.kdTextPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        // Solo se reconstruye si cambia entre 0 y >0 (no en cada dígito)
                        child: ValueListenableBuilder<bool>(
                          valueListenable: _canContinueNotifier,
                          builder: (context, canContinue, _) {
                            return FilledButton(
                              onPressed: canContinue
                                  ? () {
                                      unawaited(HapticFeedback.lightImpact());
                                      final amount = _evaluatedAmount;
                                      _setExpression(
                                        amount == amount.roundToDouble()
                                            ? amount.toStringAsFixed(0)
                                            : amount.toStringAsFixed(2),
                                      );
                                      setState(
                                        () => _step = _FlowStep.confirmation,
                                      );
                                    }
                                  : null,
                              child: const Text('Continuar'),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // PASO 2: PANTALLA DE CONFIRMACIÓN TIPO RECIBO / RESUMEN
  // ---------------------------------------------------------------------------
  Widget _buildConfirmationStep(BuildContext context) {
    final provider = context.watch<FinanceProvider>();
    final amount = _evaluatedAmount;
    final previewRates = provider.fxRates.copyWith(usdToVes: _vesPerUsdRate);
    final amountUsd =
        CurrencyConverter.toUsd(amount, _currency, previewRates);
    final equivVes = CurrencyConverter.convert(
      amount: amount,
      fromCurrency: _currency,
      toCurrency: 'VES',
      rates: previewRates,
    );
    final cat = KaudalCategories.byName(
      _category,
      isIncome: _type == TransactionType.income,
    );

    return Column(
      key: const ValueKey('step_confirmation'),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 10, 18, 6),
          child: Row(
            children: [
              MagpieCircleButton(
                icon: Icons.chevron_left_rounded,
                onTap: () => setState(() => _step = _FlowStep.amount),
              ),
              Expanded(
                child: Text(
                  'Confirmación',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              const SizedBox(width: 42),
            ],
          ),
        ),
        Expanded(
          child: ListView(
            physics: const BouncingScrollPhysics(
              parent: AlwaysScrollableScrollPhysics(),
            ),
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
            children: [
              Text(
                KaudalFormatters.formatMoney(amount, _currency),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 38,
                  fontWeight: FontWeight.w800,
                  color: context.kdTextPrimary,
                  letterSpacing: -1.2,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(height: 4),
              Text(
                KaudalFormatters.formatShortDate(_occurredAt),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  color: context.kdTextSecondary,
                ),
              ),
              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: context.kdCard,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: context.kdBorder),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: cat.color.withValues(alpha: 0.14),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(cat.icon, color: cat.color, size: 22),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _category,
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: context.kdTextPrimary,
                                ),
                              ),
                              Text(
                                _type == TransactionType.income
                                    ? 'Ingreso en $_currency'
                                    : 'Egreso en $_currency',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: context.kdTextSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        TextButton(
                          onPressed: _openDetailsSheet,
                          child: const Text('Editar'),
                        ),
                      ],
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child: Divider(),
                    ),
                    _ReceiptRow(label: 'Cuenta', value: _account),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: context.kdCard,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: context.kdBorder),
                ),
                child: Column(
                  children: [
                    _ReceiptRow(
                      label: 'Equivalencia USD',
                      value: KaudalFormatters.formatMoney(amountUsd, 'USD'),
                    ),
                    const SizedBox(height: 12),
                    _ReceiptRow(
                      label: 'Equivalencia VES',
                      value: KaudalFormatters.formatMoney(equivVes, 'VES'),
                    ),
                    const SizedBox(height: 12),
                    _ReceiptRow(
                      label: 'Tasa guardada',
                      value: KaudalFormatters.formatRate(_vesPerUsdRate, 'USD'),
                    ),
                    const SizedBox(height: 12),
                    _ReceiptRow(
                      label: 'Nota',
                      value: _note.isNotEmpty ? _note : 'Sin nota',
                      onTap: _openDetailsSheet,
                    ),
                    if (_type == TransactionType.expense) ...[
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 10),
                        child: Divider(),
                      ),
                      SwitchListTile.adaptive(
                        contentPadding: EdgeInsets.zero,
                        value: _manualAnt,
                        activeTrackColor: KaudalColors.electricBlue,
                        title: Text(
                          'Etiquetar en Radar Hormiga',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: context.kdTextPrimary,
                          ),
                        ),
                        onChanged: (val) => setState(() => _manualAnt = val),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 18),
          child: Column(
            children: [
              Text(
                'Se guardará 100% offline en SQLite conservando esta tasa.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 11.5, color: context.kdTextMuted),
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: _isSaving ? null : _confirmAndSave,
                child: _isSaving
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.3,
                          color: KaudalColors.white,
                        ),
                      )
                    : Text(
                        widget.existing == null
                            ? 'Confirmar y guardar'
                            : 'Confirmar cambios',
                      ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // PASO 3: ESTADO DE ÉXITO
  // ---------------------------------------------------------------------------
  Widget _buildSuccessStep(BuildContext context) {
    return Padding(
      key: const ValueKey('step_success'),
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 22),
      child: Column(
        children: [
          const Spacer(),
          Container(
            width: 82,
            height: 82,
            decoration: BoxDecoration(
              color: _type == TransactionType.income
                  ? KaudalColors.emerald
                  : KaudalColors.electricBlue,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: (_type == TransactionType.income
                          ? KaudalColors.emerald
                          : KaudalColors.electricBlue)
                      .withValues(alpha: 0.30),
                  blurRadius: 24,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: const Icon(
              Icons.check_rounded,
              color: KaudalColors.white,
              size: 42,
            ),
          ),
          const SizedBox(height: 24),
          Text(
            widget.existing == null
                ? 'Movimiento guardado'
                : 'Movimiento actualizado',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 8),
          Text(
            '${KaudalFormatters.formatMoney(_savedAmount, _currency)} · $_category',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: context.kdTextPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '$_account · ${KaudalFormatters.formatShortDate(_occurredAt)}',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: context.kdTextSecondary),
          ),
          const Spacer(),
          if (widget.existing == null) ...[
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      _setExpression('0');
                      setState(() {
                        _note = '';
                        _step = _FlowStep.amount;
                      });
                    },
                    child: const Text('Registrar otro'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Listo'),
                  ),
                ),
              ],
            ),
          ] else
            FilledButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Listo'),
            ),
        ],
      ),
    );
  }

  static double? _evalMath(String expr) {
    final tokens = <String>[];
    final buf = StringBuffer();
    for (int i = 0; i < expr.length; i++) {
      final ch = expr[i];
      if ('+-×÷'.contains(ch)) {
        if (buf.isNotEmpty) {
          tokens.add(buf.toString());
          buf.clear();
        }
        tokens.add(ch);
      } else {
        buf.write(ch);
      }
    }
    if (buf.isNotEmpty) tokens.add(buf.toString());
    if (tokens.isEmpty) return 0.0;
    if ('+-×÷'.contains(tokens.last)) tokens.removeLast();
    if (tokens.isEmpty) return 0.0;

    final values = <double>[];
    final ops = <String>[];
    for (int i = 0; i < tokens.length; i++) {
      if (i.isEven) {
        final v = double.tryParse(tokens[i]);
        if (v == null) return null;
        values.add(v);
      } else {
        ops.add(tokens[i]);
      }
    }
    if (values.isEmpty) return 0.0;

    final rVals = <double>[values.first];
    final rOps = <String>[];
    for (int i = 0; i < ops.length && i + 1 < values.length; i++) {
      if (ops[i] == '×') {
        rVals[rVals.length - 1] *= values[i + 1];
      } else if (ops[i] == '÷') {
        if (values[i + 1] == 0) return 0.0;
        rVals[rVals.length - 1] /= values[i + 1];
      } else {
        rOps.add(ops[i]);
        rVals.add(values[i + 1]);
      }
    }

    var total = rVals.first;
    for (int i = 0; i < rOps.length && i + 1 < rVals.length; i++) {
      if (rOps[i] == '+') {
        total += rVals[i + 1];
      } else {
        total -= rVals[i + 1];
      }
    }
    return total < 0 ? 0.0 : total;
  }
}

class _MagpieKeyRow extends StatelessWidget {
  const _MagpieKeyRow({required this.keys, required this.onTap});

  final List<String> keys;
  final ValueChanged<String> onTap;

  @override
  Widget build(BuildContext context) {
    final textColor = context.kdTextPrimary;
    return Row(
      children: keys.map((key) {
        return Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 1),
            child: TactileKeypadButton(
              height: 50,
              borderRadius: 18,
              onPressed: () => onTap(key),
              child: key == '⌫'
                  ? Icon(
                      Icons.backspace_outlined,
                      size: 21,
                      color: textColor,
                    )
                  : Text(
                      key,
                      style: TextStyle(
                        fontSize: 23,
                        fontWeight: FontWeight.w700,
                        color: textColor,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
            ),
          ),
        );
      }).toList(),
    );
  }
}

class _ReceiptRow extends StatelessWidget {
  const _ReceiptRow({
    required this.label,
    required this.value,
    this.onTap,
  });

  final String label;
  final String value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final row = Row(
      children: [
        Text(
          label,
          style: TextStyle(fontSize: 13.5, color: context.kdTextSecondary),
        ),
        const Spacer(),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: context.kdTextPrimary,
            ),
          ),
        ),
        if (onTap != null) ...[
          const SizedBox(width: 4),
          Icon(
            Icons.chevron_right_rounded,
            size: 16,
            color: context.kdTextMuted,
          ),
        ],
      ],
    );

    if (onTap == null) return row;
    return InkWell(onTap: onTap, child: row);
  }
}
