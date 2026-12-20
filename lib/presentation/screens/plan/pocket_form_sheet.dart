import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/categories.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/kaudal_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/validators.dart';
import '../../../domain/entities/savings_pocket.dart';
import '../../providers/finance_provider.dart';

const List<String> pocketColorOptions = [
  '#0066FF',
  '#10B981',
  '#38BDF8',
  '#F59E0B',
  '#F43F5E',
  '#030B1E',
];

Color parseHexColor(String hex) {
  final cleaned = hex.replaceAll('#', '');
  final value = int.tryParse('FF$cleaned', radix: 16);
  return value != null ? Color(value) : KaudalColors.electricBlue;
}

Future<void> showPocketFormSheet(
  BuildContext context, {
  SavingsPocket? existing,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    barrierColor: AppTheme.sheetBarrierColor,
    backgroundColor: context.kdCard,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (ctx) => _PocketFormSheet(existing: existing),
  );
}

Future<void> showPocketAdjustDialog(
  BuildContext context, {
  required SavingsPocket pocket,
  required bool isDeposit,
}) async {
  final amountCtrl = TextEditingController();
  final formKey = GlobalKey<FormState>();
  bool registerTx = true;

  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setDialogState) => AlertDialog(
        title: Text(
          isDeposit ? 'Aportar a ${pocket.name}' : 'Retirar de ${pocket.name}',
        ),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: amountCtrl,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                validator: (v) {
                  final err =
                      KaudalValidators.positiveAmount(v, label: 'El monto');
                  if (err != null) return err;
                  final val = KaudalValidators.parseAmount(v)!;
                  if (!isDeposit && val > pocket.currentAmount + 0.005) {
                    return 'No puedes retirar más del saldo ahorrado.';
                  }
                  return null;
                },
                decoration: InputDecoration(
                  labelText: 'Monto (${pocket.currency})',
                  prefixText:
                      '${KaudalFormatters.currencySymbol(pocket.currency)} ',
                ),
              ),
              const SizedBox(height: 8),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: registerTx,
                onChanged: (v) => setDialogState(() => registerTx = v ?? true),
                title: const Text(
                  'Registrar también en Movimientos',
                  style: TextStyle(fontSize: 13),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () {
              if (formKey.currentState?.validate() ?? false) {
                Navigator.of(ctx).pop(true);
              }
            },
            child: Text(isDeposit ? 'Aportar' : 'Retirar'),
          ),
        ],
      ),
    ),
  );

  if (ok == true && context.mounted) {
    final amount = KaudalValidators.parseAmount(amountCtrl.text)!;
    await context.read<FinanceProvider>().adjustPocket(
          pocket: pocket,
          deltaAmount: isDeposit ? amount : -amount,
          registerAsTransaction: registerTx,
        );
  }
  amountCtrl.dispose();
}

class _PocketFormSheet extends StatefulWidget {
  const _PocketFormSheet({this.existing});

  final SavingsPocket? existing;

  @override
  State<_PocketFormSheet> createState() => _PocketFormSheetState();
}

class _PocketFormSheetState extends State<_PocketFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _targetController;
  late final TextEditingController _currentController;

  late String _currency;
  late String _colorHex;
  DateTime? _targetDate;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final ex = widget.existing;
    _nameController = TextEditingController(text: ex?.name ?? '');
    _targetController = TextEditingController(
      text: ex != null ? ex.targetAmount.toStringAsFixed(2) : '',
    );
    _currentController = TextEditingController(
      text: ex != null ? ex.currentAmount.toStringAsFixed(2) : '0.00',
    );
    _currency =
        ex?.currency ?? context.read<FinanceProvider>().displayCurrency;
    _colorHex = ex?.colorHex ?? pocketColorOptions.first;
    _targetDate = ex?.targetDate;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _targetController.dispose();
    _currentController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _isSaving = true);
    try {
      await context.read<FinanceProvider>().savePocket(
            id: widget.existing?.id,
            name: _nameController.text.trim(),
            targetAmount: KaudalValidators.parseAmount(_targetController.text)!,
            currentAmount:
                KaudalValidators.parseAmount(_currentController.text) ?? 0.0,
            currency: _currency,
            colorHex: _colorHex,
            iconName: 'savings',
            targetDate: _targetDate,
          );
      if (mounted) Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 42,
                  height: 4.5,
                  margin: const EdgeInsets.only(bottom: 14),
                  decoration: BoxDecoration(
                    color: context.kdBorder,
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.existing == null
                          ? 'Nuevo bolsillo de ahorro'
                          : 'Editar bolsillo',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  if (widget.existing != null)
                    IconButton(
                      onPressed: () async {
                        await context
                            .read<FinanceProvider>()
                            .deletePocket(widget.existing!.id);
                        if (context.mounted) Navigator.of(context).pop();
                      },
                      icon: const Icon(
                        Icons.delete_outline_rounded,
                        color: KaudalColors.rose,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _nameController,
                textCapitalization: TextCapitalization.sentences,
                validator: (v) =>
                    KaudalValidators.requiredText(v, label: 'El nombre'),
                decoration: const InputDecoration(
                  labelText: 'Nombre del sobre / meta',
                  hintText: 'Ej. Fondo de emergencia, Cauchos, Viaje...',
                ),
              ),
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 3,
                    child: TextFormField(
                      controller: _targetController,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      validator: (v) =>
                          KaudalValidators.positiveAmount(v, label: 'La meta'),
                      decoration: InputDecoration(
                        labelText: 'Meta objetivo',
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
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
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
              const SizedBox(height: 12),
              TextFormField(
                controller: _currentController,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                validator: (v) => KaudalValidators.nonNegativeAmount(
                  v,
                  label: 'El monto inicial',
                ),
                decoration: InputDecoration(
                  labelText: 'Ahorro actual',
                  prefixText:
                      '${KaudalFormatters.currencySymbol(_currency)} ',
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Color del bolsillo',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: pocketColorOptions.map((hex) {
                  final color = parseHexColor(hex);
                  final selected = _colorHex == hex;
                  return InkWell(
                    onTap: () => setState(() => _colorHex = hex),
                    borderRadius: BorderRadius.circular(24),
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: color,
                        shape: BoxShape.circle,
                        border: selected
                            ? Border.all(
                                color: context.kdTextPrimary,
                                width: 3,
                              )
                            : null,
                      ),
                      child: selected
                          ? const Icon(
                              Icons.check_rounded,
                              color: KaudalColors.white,
                              size: 20,
                            )
                          : null,
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: _isSaving ? null : _save,
                child: Text(
                  widget.existing == null
                      ? 'Crear bolsillo'
                      : 'Guardar cambios',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
