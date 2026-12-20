import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/categories.dart';
import '../../../core/services/currency_converter.dart';
import '../../../core/theme/kaudal_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/validators.dart';
import '../../../domain/entities/finance_transaction.dart';
import '../../providers/finance_provider.dart';

Future<void> showTransactionFormSheet(
  BuildContext context, {
  FinanceTransaction? existing,
  TransactionType initialType = TransactionType.expense,
  double? initialAmount,
  String? initialCurrency,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: KaudalColors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (ctx) => _TransactionFormSheet(
      existing: existing,
      initialType: existing?.type ?? initialType,
      initialAmount: initialAmount,
      initialCurrency: initialCurrency,
    ),
  );
}

class _TransactionFormSheet extends StatefulWidget {
  const _TransactionFormSheet({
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
  State<_TransactionFormSheet> createState() => _TransactionFormSheetState();
}

class _TransactionFormSheetState extends State<_TransactionFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _amountController;
  late final TextEditingController _noteController;
  late final TextEditingController _rateController;

  late TransactionType _type;
  late String _currency;
  late String _category;
  late String _account;
  late DateTime _occurredAt;
  bool _manualAnt = false;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final provider = context.read<FinanceProvider>();
    final ex = widget.existing;
    _type = ex?.type ?? widget.initialType;
    _currency = (ex?.currency ?? widget.initialCurrency ?? provider.displayCurrency)
        .toUpperCase();
    _category = ex?.category ??
        (_type == TransactionType.income
            ? KaudalCategories.incomeCategories.first.name
            : KaudalCategories.expenseCategories.first.name);
    _account = ex?.accountName ?? 'Efectivo';
    _occurredAt = ex?.occurredAt ?? DateTime.now();
    _manualAnt = ex?.isAntExpense ?? false;

    final startAmount = ex?.amount ?? widget.initialAmount;
    _amountController = TextEditingController(
      text: startAmount != null ? startAmount.toStringAsFixed(2) : '',
    );
    _noteController = TextEditingController(text: ex?.note ?? '');
    final initialRate = ex?.fxRateVesPerUsd ?? provider.fxRates.usdToVes;
    _rateController = TextEditingController(
      text: initialRate.toStringAsFixed(2),
    );
  }

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    _rateController.dispose();
    super.dispose();
  }

  void _onTypeChanged(TransactionType next) {
    if (_type == next) return;
    setState(() {
      _type = next;
      final list = next == TransactionType.income
          ? KaudalCategories.incomeCategories
          : KaudalCategories.expenseCategories;
      _category = list.first.name;
      if (next == TransactionType.income) _manualAnt = false;
    });
  }

  Future<void> _pickDate() async {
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

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final amount = KaudalValidators.parseAmount(_amountController.text)!;
    final rate = KaudalValidators.parseAmount(_rateController.text);

    setState(() => _isSaving = true);
    try {
      final provider = context.read<FinanceProvider>();
      final effectiveRates = (rate != null && rate > 0)
          ? provider.fxRates.copyWith(usdToVes: rate)
          : provider.fxRates;
      final amountUsd = CurrencyConverter.toUsd(amount, _currency, effectiveRates);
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
        note: _noteController.text.trim(),
        occurredAt: _occurredAt,
        manualAntFlag: shouldBeAnt,
        customVesPerUsdRate: rate,
        relatedDebtId: widget.existing?.relatedDebtId,
        relatedPocketId: widget.existing?.relatedPocketId,
      );
      if (mounted) Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _delete() async {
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
    final provider = context.watch<FinanceProvider>();
    final categories = _type == TransactionType.income
        ? KaudalCategories.incomeCategories
        : KaudalCategories.expenseCategories;

    final parsedAmount = KaudalValidators.parseAmount(_amountController.text) ?? 0.0;
    final parsedRate = KaudalValidators.parseAmount(_rateController.text) ??
        provider.fxRates.usdToVes;
    final previewRates = provider.fxRates.copyWith(
      usdToVes: parsedRate > 0 ? parsedRate : provider.fxRates.usdToVes,
    );
    final equivalentText = _currency == 'VES'
        ? '≈ ${KaudalFormatters.formatMoney(CurrencyConverter.convert(amount: parsedAmount, fromCurrency: 'VES', toCurrency: 'USD', rates: previewRates), 'USD')}'
        : '≈ ${KaudalFormatters.formatMoney(CurrencyConverter.convert(amount: parsedAmount, fromCurrency: _currency, toCurrency: 'VES', rates: previewRates), 'VES')}';

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: KaudalColors.border,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.existing == null
                          ? 'Nuevo movimiento'
                          : 'Editar movimiento',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  if (widget.existing != null)
                    IconButton(
                      onPressed: _delete,
                      tooltip: 'Eliminar',
                      icon: const Icon(
                        Icons.delete_outline_rounded,
                        color: KaudalColors.rose,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 14),

              // Selector Ingreso / Egreso
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: KaudalColors.surfaceMuted,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: _TypeTab(
                        label: 'Egreso',
                        icon: Icons.arrow_downward_rounded,
                        selected: _type == TransactionType.expense,
                        activeColor: KaudalColors.rose,
                        onTap: () => _onTypeChanged(TransactionType.expense),
                      ),
                    ),
                    Expanded(
                      child: _TypeTab(
                        label: 'Ingreso',
                        icon: Icons.arrow_upward_rounded,
                        selected: _type == TransactionType.income,
                        activeColor: KaudalColors.emerald,
                        onTap: () => _onTypeChanged(TransactionType.income),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Monto + Moneda
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 3,
                    child: TextFormField(
                      controller: _amountController,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      onChanged: (_) => setState(() {}),
                      validator: (v) =>
                          KaudalValidators.positiveAmount(v, label: 'El monto'),
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: KaudalColors.navy,
                      ),
                      decoration: InputDecoration(
                        labelText: 'Monto',
                        prefixText:
                            '${KaudalFormatters.currencySymbol(_currency)} ',
                        hintText: '0.00',
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: DropdownButtonFormField<String>(
                      initialValue: _currency,
                      decoration: const InputDecoration(labelText: 'Moneda'),
                      items: KaudalCategories.supportedCurrencies
                          .map(
                            (code) => DropdownMenuItem(
                              value: code,
                              child: Text(
                                code,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (val) {
                        if (val != null) setState(() => _currency = val);
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),

              // Snapshot de tasa de cambio + equivalencia real
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: KaudalColors.electricBlueSoft,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.currency_exchange_rounded,
                      size: 18,
                      color: KaudalColors.electricBlue,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Equivalencia guardada: $equivalentText',
                            style: const TextStyle(
                              color: KaudalColors.navy,
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const Text(
                            'Se conserva la tasa de este momento en SQLite.',
                            style: TextStyle(
                              color: KaudalColors.textSecondary,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(
                      width: 96,
                      child: TextFormField(
                        controller: _rateController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        onChanged: (_) => setState(() {}),
                        validator: (v) =>
                            KaudalValidators.positiveAmount(v, label: 'Tasa'),
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                        decoration: const InputDecoration(
                          isDense: true,
                          fillColor: KaudalColors.white,
                          contentPadding:
                              EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                          labelText: 'Bs/\$',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Categorías
              Text(
                'Categoría',
                style: Theme.of(context).textTheme.labelLarge,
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
                    onSelected: (_) => setState(() => _category = item.name),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),

              // Cuenta y fecha
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: KaudalCategories.accounts.contains(_account)
                          ? _account
                          : KaudalCategories.accounts.first,
                      decoration: const InputDecoration(labelText: 'Cuenta'),
                      items: KaudalCategories.accounts
                          .map(
                            (acc) => DropdownMenuItem(
                              value: acc,
                              child: Text(
                                acc,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setState(() => _account = v);
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: InkWell(
                      onTap: _pickDate,
                      borderRadius: BorderRadius.circular(16),
                      child: InputDecorator(
                        decoration: const InputDecoration(
                          labelText: 'Fecha',
                          suffixIcon: Icon(Icons.calendar_today_rounded, size: 18),
                        ),
                        child: Text(
                          KaudalFormatters.formatShortDate(_occurredAt),
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              TextFormField(
                controller: _noteController,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Nota o descripción (opcional)',
                  hintText: 'Ej. Café con pan, mercado semanal, pago móvil...',
                ),
              ),

              if (_type == TransactionType.expense) ...[
                const SizedBox(height: 8),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  value: _manualAnt,
                  activeTrackColor: KaudalColors.electricBlue,
                  title: const Text(
                    'Marcar en Radar de gastos hormiga',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    'También se detectan automáticamente egresos ≤ \$${(provider.currentUser?.antExpenseThresholdUsd ?? 10).toStringAsFixed(0)} USD.',
                    style: const TextStyle(fontSize: 12),
                  ),
                  onChanged: (v) => setState(() => _manualAnt = v),
                ),
              ],
              const SizedBox(height: 18),

              FilledButton(
                onPressed: _isSaving ? null : _save,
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
                            ? 'Guardar movimiento'
                            : 'Actualizar movimiento',
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TypeTab extends StatelessWidget {
  const _TypeTab({
    required this.label,
    required this.icon,
    required this.selected,
    required this.activeColor,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final Color activeColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(13),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(vertical: 11),
        decoration: BoxDecoration(
          color: selected ? activeColor : Colors.transparent,
          borderRadius: BorderRadius.circular(13),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 18,
              color: selected ? KaudalColors.white : KaudalColors.textSecondary,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                color: selected ? KaudalColors.white : KaudalColors.textSecondary,
                fontWeight: FontWeight.w700,
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
