import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/kaudal_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/validators.dart';
import '../../../domain/entities/debt.dart';
import '../../../domain/entities/installment.dart';
import '../../providers/finance_provider.dart';

Future<void> showDebtDetailSheet(BuildContext context, String debtId) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    barrierColor: AppTheme.sheetBarrierColor,
    backgroundColor: context.kdCard,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (ctx) => _DebtDetailSheet(debtId: debtId),
  );
}

class _DebtDetailSheet extends StatelessWidget {
  const _DebtDetailSheet({required this.debtId});

  final String debtId;

  Future<void> _showPartialPaymentDialog(
    BuildContext context,
    Debt debt,
  ) async {
    final amountCtrl = TextEditingController(
      text: debt.remainingAmount.toStringAsFixed(2),
    );
    final noteCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();
    bool registerTx = true;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Registrar abono parcial'),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Saldo restante: ${KaudalFormatters.formatMoney(debt.remainingAmount, debt.currency)}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: KaudalColors.electricBlue,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: amountCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  validator: (v) {
                    final err = KaudalValidators.positiveAmount(
                      v,
                      label: 'El abono',
                    );
                    if (err != null) return err;
                    final parsed = KaudalValidators.parseAmount(v)!;
                    if (parsed > debt.remainingAmount + 0.01) {
                      return 'Supera el saldo pendiente.';
                    }
                    return null;
                  },
                  decoration: InputDecoration(
                    labelText: 'Monto a abonar (${debt.currency})',
                  ),
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: noteCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Nota (opcional)',
                    hintText: 'Ej. Pago móvil referencia 4821',
                  ),
                ),
                const SizedBox(height: 8),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: registerTx,
                  onChanged: (v) => setDialogState(() => registerTx = v ?? true),
                  title: const Text(
                    'Reflejar también en Movimientos',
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
              child: const Text('Guardar abono'),
            ),
          ],
        ),
      ),
    );

    if (confirmed == true && context.mounted) {
      final parsed = KaudalValidators.parseAmount(amountCtrl.text)!;
      await context.read<FinanceProvider>().recordPartialPayment(
            debt: debt,
            amount: parsed,
            note: noteCtrl.text.trim(),
            registerAsTransaction: registerTx,
          );
    }

    amountCtrl.dispose();
    noteCtrl.dispose();
  }

  Future<void> _editInstallmentDate(
    BuildContext context,
    Installment inst,
  ) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: inst.dueDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
      locale: const Locale('es', 'VE'),
      helpText: 'Nueva fecha para cuota #${inst.installmentNumber}',
    );
    if (picked != null && context.mounted) {
      await context.read<FinanceProvider>().updateInstallmentDueDate(
            installmentId: inst.id,
            newDueDate: picked,
          );
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<FinanceProvider>();
    Debt? debt;
    for (final d in provider.debts) {
      if (d.id == debtId) {
        debt = d;
        break;
      }
    }

    if (debt == null) {
      return const Padding(
        padding: EdgeInsets.all(24),
        child: Center(child: Text('Registro no encontrado.')),
      );
    }

    final installments = provider.installmentsForDebt(debt.id);
    final payments = provider.paymentsForDebt(debt.id);
    final isPayable = debt.direction == DebtDirection.payable;
    final accent = isPayable ? KaudalColors.rose : KaudalColors.emerald;

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.85,
      maxChildSize: 0.95,
      minChildSize: 0.5,
      builder: (ctx, scrollController) {
        return ListView(
          controller: scrollController,
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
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
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: accent.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          debt!.direction.label,
                          style: TextStyle(
                            color: accent,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        debt.title,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      Text(
                        '${debt.counterparty} · ${debt.frequency.label}',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Eliminar deuda',
                  onPressed: () async {
                    final ok = await showDialog<bool>(
                      context: context,
                      builder: (dCtx) => AlertDialog(
                        title: const Text('Eliminar registro'),
                        content: const Text(
                          'Se eliminarán esta deuda, sus cuotas y su historial de abonos.',
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.of(dCtx).pop(false),
                            child: const Text('Cancelar'),
                          ),
                          FilledButton(
                            style: FilledButton.styleFrom(
                              backgroundColor: KaudalColors.rose,
                            ),
                            onPressed: () => Navigator.of(dCtx).pop(true),
                            child: const Text('Eliminar'),
                          ),
                        ],
                      ),
                    );
                    if (ok == true && context.mounted) {
                      await provider.deleteDebt(debt!.id);
                      if (context.mounted) Navigator.of(context).pop();
                    }
                  },
                  icon: const Icon(
                    Icons.delete_outline_rounded,
                    color: KaudalColors.rose,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Resumen de saldo restante y progreso
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: context.kdScaffold,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: context.kdBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Saldo restante',
                            style: TextStyle(
                              fontSize: 12,
                              color: context.kdTextMuted,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            KaudalFormatters.formatMoney(
                              debt.remainingAmount,
                              debt.currency,
                            ),
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.w800,
                              color: context.kdTextPrimary,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            'Abonado / Total',
                            style: TextStyle(
                              fontSize: 12,
                              color: context.kdTextMuted,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${KaudalFormatters.formatMoney(debt.paidAmount, debt.currency)} / ${KaudalFormatters.formatMoney(debt.totalAmount, debt.currency)}',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: context.kdTextSecondary,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: debt.progress,
                      minHeight: 9,
                      backgroundColor: context.kdBorder,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        debt.isSettled ? KaudalColors.emerald : accent,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (!debt.isSettled)
                    FilledButton.icon(
                      onPressed: () => _showPartialPaymentDialog(context, debt!),
                      icon: const Icon(Icons.payments_outlined, size: 18),
                      label: const Text('Registrar abono parcial'),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            Text(
              'Cuotas (${installments.where((i) => i.isPaid).length}/${installments.length} pagadas)',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),

            ...installments.map((inst) {
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                decoration: BoxDecoration(
                  color: inst.isPaid
                      ? context.kdEmeraldSoft
                      : context.kdCard,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: inst.isOverdue
                        ? KaudalColors.rose
                        : (inst.isPaid
                            ? KaudalColors.emerald.withValues(alpha: 0.4)
                            : context.kdBorder),
                  ),
                ),
                child: ListTile(
                  leading: Checkbox(
                    value: inst.isPaid,
                    activeColor: KaudalColors.emerald,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(6),
                    ),
                    onChanged: (checked) async {
                      if (checked == null) return;
                      await provider.toggleInstallmentPaid(
                        debt: debt!,
                        installment: inst,
                        isPaid: checked,
                        registerAsTransaction: checked,
                      );
                    },
                  ),
                  title: Text(
                    'Cuota #${inst.installmentNumber} · ${KaudalFormatters.formatMoney(inst.amount, debt!.currency)}',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                      decoration:
                          inst.isPaid ? TextDecoration.lineThrough : null,
                      color: context.kdTextPrimary,
                    ),
                  ),
                  subtitle: Text(
                    inst.isPaid
                        ? 'Pagada · Vencía ${KaudalFormatters.formatShortDate(inst.dueDate)}'
                        : (inst.paidAmount > 0
                            ? 'Abonado ${KaudalFormatters.formatMoney(inst.paidAmount, debt.currency)} · Vence ${KaudalFormatters.formatShortDate(inst.dueDate)}'
                            : '${inst.isOverdue ? 'Vencida' : 'Pendiente'} · ${KaudalFormatters.formatShortDate(inst.dueDate)}'),
                    style: TextStyle(
                      fontSize: 12,
                      color: inst.isOverdue
                          ? KaudalColors.rose
                          : context.kdTextSecondary,
                    ),
                  ),
                  trailing: IconButton(
                    tooltip: 'Editar fecha de esta cuota',
                    onPressed: () => _editInstallmentDate(context, inst),
                    icon: const Icon(
                      Icons.edit_calendar_rounded,
                      size: 19,
                      color: KaudalColors.electricBlue,
                    ),
                  ),
                ),
              );
            }),

            if (payments.isNotEmpty) ...[
              const SizedBox(height: 16),
              Text(
                'Historial de abonos (${payments.length})',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              ...payments.map(
                (pay) => ListTile(
                  dense: true,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 6),
                  leading: CircleAvatar(
                    radius: 16,
                    backgroundColor: context.kdEmeraldSoft,
                    child: const Icon(
                      Icons.check_rounded,
                      size: 16,
                      color: KaudalColors.emerald,
                    ),
                  ),
                  title: Text(
                    KaudalFormatters.formatMoney(pay.amount, pay.currency),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    '${pay.note} · ${KaudalFormatters.formatTimestamp(pay.paidAt)}',
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}
