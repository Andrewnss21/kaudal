import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/categories.dart';
import '../../../core/services/installment_calculator.dart';
import '../../../core/theme/kaudal_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/validators.dart';
import '../../../domain/entities/debt.dart';
import '../../providers/finance_provider.dart';

/// Formulario de creación de Deudas (Por pagar) y Cuentas por cobrar,
/// con cálculo automático de cuotas sin desfase y vista previa editable fecha por fecha.
class DebtFormScreen extends StatefulWidget {
  const DebtFormScreen({
    super.key,
    this.initialDirection = DebtDirection.payable,
  });

  final DebtDirection initialDirection;

  @override
  State<DebtFormScreen> createState() => _DebtFormScreenState();
}

class _DebtFormScreenState extends State<DebtFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _counterpartyController = TextEditingController();
  final _amountController = TextEditingController();
  final _countController = TextEditingController(text: '3');
  final _customDaysController = TextEditingController(text: '10');
  final _notesController = TextEditingController();

  late DebtDirection _direction;
  String _currency = 'USD';
  InstallmentFrequency _frequency = InstallmentFrequency.biweekly;
  DateTime _startDate = DateTime.now();
  List<InstallmentDraft> _preview = const [];
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _direction = widget.initialDirection;
    _currency = context.read<FinanceProvider>().displayCurrency;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _counterpartyController.dispose();
    _amountController.dispose();
    _countController.dispose();
    _customDaysController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _regeneratePreview() {
    final amount = KaudalValidators.parseAmount(_amountController.text);
    final count = _frequency == InstallmentFrequency.single
        ? 1
        : (int.tryParse(_countController.text.trim()) ?? 0);
    final customDays = int.tryParse(_customDaysController.text.trim()) ?? 10;

    if (amount == null || amount <= 0 || count < 1 || count > 60) {
      setState(() => _preview = const []);
      return;
    }

    setState(() {
      _preview = InstallmentCalculator.generate(
        totalAmount: amount,
        count: count,
        frequency: _frequency,
        startDate: _startDate,
        customIntervalDays: customDays < 1 ? 1 : customDays,
      );
    });
  }

  Future<void> _pickStartDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _startDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
      locale: const Locale('es', 'VE'),
    );
    if (picked != null) {
      setState(() => _startDate = picked);
      _regeneratePreview();
    }
  }

  Future<void> _editSinglePreviewDate(int index) async {
    final current = _preview[index];
    final picked = await showDatePicker(
      context: context,
      initialDate: current.dueDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
      locale: const Locale('es', 'VE'),
      helpText: 'Editar fecha de cuota #${current.number}',
    );
    if (picked != null) {
      setState(() {
        _preview = InstallmentCalculator.updateSingleDate(
          _preview,
          index,
          picked,
        );
      });
    }
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_preview.isEmpty) {
      _regeneratePreview();
      if (_preview.isEmpty) return;
    }

    final amount = KaudalValidators.parseAmount(_amountController.text)!;
    setState(() => _isSaving = true);
    try {
      await context.read<FinanceProvider>().createDebt(
            direction: _direction,
            title: _titleController.text.trim(),
            counterparty: _counterpartyController.text.trim(),
            totalAmount: amount,
            currency: _currency,
            frequency: _frequency,
            startDate: _startDate,
            drafts: _preview,
            notes: _notesController.text.trim(),
          );
      if (mounted) Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          _direction == DebtDirection.payable
              ? 'Nueva deuda / factura'
              : 'Nueva cuenta por cobrar',
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 36),
          children: [
            // Por pagar vs Por cobrar
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: context.kdSurfaceMuted,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: _DirectionOption(
                      label: 'Por pagar (Deuda)',
                      selected: _direction == DebtDirection.payable,
                      accent: KaudalColors.rose,
                      onTap: () =>
                          setState(() => _direction = DebtDirection.payable),
                    ),
                  ),
                  Expanded(
                    child: _DirectionOption(
                      label: 'Por cobrar',
                      selected: _direction == DebtDirection.receivable,
                      accent: KaudalColors.emerald,
                      onTap: () =>
                          setState(() => _direction = DebtDirection.receivable),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            TextFormField(
              controller: _titleController,
              textCapitalization: TextCapitalization.sentences,
              validator: (v) =>
                  KaudalValidators.requiredText(v, label: 'El concepto'),
              decoration: const InputDecoration(
                labelText: 'Concepto o factura',
                hintText: 'Ej. Compra teléfono Cashea, Préstamo...',
              ),
            ),
            const SizedBox(height: 12),

            TextFormField(
              controller: _counterpartyController,
              textCapitalization: TextCapitalization.words,
              validator: (v) => KaudalValidators.requiredText(
                v,
                label: _direction == DebtDirection.payable
                    ? 'Acreedor'
                    : 'Deudor',
              ),
              decoration: InputDecoration(
                labelText: _direction == DebtDirection.payable
                    ? '¿A quién le debes?'
                    : '¿Quién te debe?',
                hintText: 'Ej. Cashea, Carlos Pérez, Fibex...',
              ),
            ),
            const SizedBox(height: 12),

            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 3,
                  child: TextFormField(
                    controller: _amountController,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    onChanged: (_) => _regeneratePreview(),
                    validator: (v) => KaudalValidators.positiveAmount(
                      v,
                      label: 'El monto total',
                    ),
                    decoration: InputDecoration(
                      labelText: 'Monto total',
                      prefixText:
                          '${KaudalFormatters.currencySymbol(_currency)} ',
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
                              style:
                                  const TextStyle(fontWeight: FontWeight.w700),
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => _currency = v);
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            Text(
              'Frecuencia de cuotas',
              style: Theme.of(context).textTheme.labelLarge,
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: InstallmentFrequency.values.map((freq) {
                final selected = _frequency == freq;
                return ChoiceChip(
                  selected: selected,
                  label: Text(freq.label),
                  onSelected: (_) {
                    setState(() {
                      _frequency = freq;
                      if (freq == InstallmentFrequency.single) {
                        _countController.text = '1';
                      } else if ((int.tryParse(_countController.text) ?? 1) < 2) {
                        _countController.text = '3';
                      }
                    });
                    _regeneratePreview();
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 14),

            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (_frequency != InstallmentFrequency.single) ...[
                  Expanded(
                    child: TextFormField(
                      controller: _countController,
                      keyboardType: TextInputType.number,
                      onChanged: (_) => _regeneratePreview(),
                      validator: KaudalValidators.installmentCount,
                      decoration: const InputDecoration(
                        labelText: 'N° de cuotas',
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                ],
                if (_frequency == InstallmentFrequency.custom) ...[
                  Expanded(
                    child: TextFormField(
                      controller: _customDaysController,
                      keyboardType: TextInputType.number,
                      onChanged: (_) => _regeneratePreview(),
                      validator: (v) {
                        final days = int.tryParse((v ?? '').trim());
                        if (days == null || days < 1) {
                          return 'Mínimo 1 día';
                        }
                        return null;
                      },
                      decoration: const InputDecoration(
                        labelText: 'Cada (días)',
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                ],
                Expanded(
                  flex: 2,
                  child: InkWell(
                    onTap: _pickStartDate,
                    borderRadius: BorderRadius.circular(16),
                    child: InputDecorator(
                      decoration: const InputDecoration(
                        labelText: 'Fecha 1ra cuota',
                        suffixIcon: Icon(Icons.calendar_today_rounded, size: 18),
                      ),
                      child: Text(
                        KaudalFormatters.formatShortDate(_startDate),
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            TextFormField(
              controller: _notesController,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Notas (opcional)',
                hintText: 'Detalles del acuerdo o número de referencia...',
              ),
            ),
            const SizedBox(height: 20),

            // Vista previa editable fecha por fecha
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Vista previa de cuotas (${_preview.length})',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                if (_preview.isNotEmpty)
                  TextButton.icon(
                    onPressed: _regeneratePreview,
                    icon: const Icon(Icons.refresh_rounded, size: 16),
                    label: const Text('Recalcular'),
                  ),
              ],
            ),
            const Text(
              'Toca cualquier fecha para ajustarla individualmente sin desfasar las demás cuotas.',
              style: TextStyle(fontSize: 12, color: KaudalColors.textMuted),
            ),
            const SizedBox(height: 10),

            if (_preview.isEmpty)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: context.kdCard,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: context.kdBorder),
                ),
                child: Text(
                  'Ingresa el monto total y la cantidad de cuotas para generar el calendario automáticamente.',
                  style: TextStyle(
                    fontSize: 13,
                    color: context.kdTextSecondary,
                  ),
                ),
              )
            else
              Container(
                decoration: BoxDecoration(
                  color: context.kdCard,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: context.kdBorder),
                ),
                child: Column(
                  children: [
                    for (int i = 0; i < _preview.length; i++) ...[
                      if (i > 0) const Divider(indent: 16, endIndent: 16),
                      ListTile(
                        dense: true,
                        leading: CircleAvatar(
                          radius: 15,
                          backgroundColor: context.kdPrimarySoft,
                          child: Text(
                            '${_preview[i].number}',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: KaudalColors.electricBlue,
                            ),
                          ),
                        ),
                        title: Text(
                          KaudalFormatters.formatMoney(
                            _preview[i].amount,
                            _currency,
                          ),
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                            color: context.kdTextPrimary,
                          ),
                        ),
                        subtitle: Text(
                          'Vence: ${KaudalFormatters.formatShortDate(_preview[i].dueDate)}',
                          style: const TextStyle(fontSize: 12),
                        ),
                        trailing: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(0, 34),
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                          ),
                          onPressed: () => _editSinglePreviewDate(i),
                          icon: const Icon(Icons.edit_calendar_rounded, size: 15),
                          label: const Text(
                            'Fecha',
                            style: TextStyle(fontSize: 12),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            const SizedBox(height: 22),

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
                  : const Text('Guardar plan en SQLite'),
            ),
          ],
        ),
      ),
    );
  }
}

class _DirectionOption extends StatelessWidget {
  const _DirectionOption({
    required this.label,
    required this.selected,
    required this.accent,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final Color accent;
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
          color: selected ? accent : Colors.transparent,
          borderRadius: BorderRadius.circular(13),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: selected ? KaudalColors.white : context.kdTextSecondary,
          ),
        ),
      ),
    );
  }
}
