import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/kaudal_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/validators.dart';
import '../../../domain/entities/savings_pocket.dart';
import '../../providers/finance_provider.dart';
import '../../widgets/magpie_widgets.dart';
import 'pocket_form_sheet.dart';

/// Pantalla de Meta / Bolsillo estilo Magpie ("Savings Goal"):
/// - Tarjeta limpia con porcentaje, progreso y saldo restante.
/// - Bottom sheet con fondo oscurecido (`barrierColor`), manija superior,
///   chips de aporte rápido, botón de monto personalizado y vista previa en vivo
///   del nuevo porcentaje y barra antes de confirmar.
/// - Estado de éxito integrado tras aportar.
class PocketDetailScreen extends StatefulWidget {
  const PocketDetailScreen({super.key, required this.pocketId});

  final String pocketId;

  @override
  State<PocketDetailScreen> createState() => _PocketDetailScreenState();
}

class _PocketDetailScreenState extends State<PocketDetailScreen> {
  double? _lastAddedAmount;

  List<double> _quickAmountsFor(String currency) {
    return switch (currency.toUpperCase()) {
      'VES' => const [500, 1500, 5000],
      _ => const [25, 50, 100],
    };
  }

  Future<void> _openQuickSaveSheet(SavingsPocket pocket) async {
    final presets = _quickAmountsFor(pocket.currency);
    double selectedAmount = presets[1];
    bool customMode = false;
    bool registerTx = true;
    final customCtrl = TextEditingController();

    final added = await showModalBottomSheet<double>(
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
            final currentAmt = customMode
                ? (KaudalValidators.parseAmount(customCtrl.text) ?? 0.0)
                : selectedAmount;
            final projectedTotal = pocket.currentAmount + currentAmt;
            final projectedProgress = pocket.targetAmount <= 0
                ? 1.0
                : (projectedTotal / pocket.targetAmount).clamp(0.0, 1.0);
            final projectedPct = (projectedProgress * 100).round();
            final pocketColor = parseHexColor(pocket.colorHex);

            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(ctx).viewInsets.bottom,
              ),
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(22, 12, 22, 26),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const MagpieSheetHandle(),
                    Text(
                      'Aportar a ${pocket.name}',
                      textAlign: TextAlign.center,
                      style: Theme.of(ctx).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Elige un monto para apartar en tu meta.',
                      textAlign: TextAlign.center,
                      style: Theme.of(ctx).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 18),

                    // Chips de aporte rápido + botón teclado (exacto a Magpie)
                    Row(
                      children: [
                        for (final preset in presets) ...[
                          Expanded(
                            child: InkWell(
                              onTap: () => setModalState(() {
                                customMode = false;
                                selectedAmount = preset;
                              }),
                              borderRadius: BorderRadius.circular(18),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 160),
                                height: 50,
                                decoration: BoxDecoration(
                                  color: !customMode && selectedAmount == preset
                                      ? KaudalColors.electricBlue
                                      : ctx.kdSurfaceMuted,
                                  borderRadius: BorderRadius.circular(18),
                                ),
                                alignment: Alignment.center,
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                    ),
                                    child: Text(
                                      pocket.currency == 'VES'
                                          ? 'Bs ${preset.toStringAsFixed(0)}'
                                          : '\$${preset.toStringAsFixed(0)}',
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w800,
                                        color: !customMode &&
                                                selectedAmount == preset
                                            ? KaudalColors.white
                                            : ctx.kdTextPrimary,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                        ],
                        InkWell(
                          onTap: () =>
                              setModalState(() => customMode = !customMode),
                          borderRadius: BorderRadius.circular(18),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 160),
                            width: 50,
                            height: 50,
                            decoration: BoxDecoration(
                              color: customMode
                                  ? KaudalColors.electricBlue
                                  : ctx.kdSurfaceMuted,
                              borderRadius: BorderRadius.circular(18),
                            ),
                            child: Icon(
                              Icons.keyboard_outlined,
                              size: 20,
                              color: customMode
                                  ? KaudalColors.white
                                  : ctx.kdTextPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),

                    if (customMode) ...[
                      const SizedBox(height: 12),
                      TextField(
                        controller: customCtrl,
                        autofocus: true,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        onChanged: (_) => setModalState(() {}),
                        decoration: InputDecoration(
                          labelText: 'Monto personalizado (${pocket.currency})',
                          prefixText:
                              '${KaudalFormatters.currencySymbol(pocket.currency)} ',
                        ),
                      ),
                    ],

                    const SizedBox(height: 16),

                    // Vista previa en vivo del nuevo porcentaje y progreso antes de confirmar
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: ctx.kdSurfaceMuted,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'Tu meta quedará en ${KaudalFormatters.formatMoney(projectedTotal, pocket.currency)} de ${KaudalFormatters.formatMoney(pocket.targetAmount, pocket.currency)}',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: ctx.kdTextPrimary,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 9,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: ctx.kdPrimarySoft,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  '$projectedPct%',
                                  style: const TextStyle(
                                    color: KaudalColors.electricBlue,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: Stack(
                              children: [
                                LinearProgressIndicator(
                                  value: projectedProgress,
                                  minHeight: 8,
                                  backgroundColor: ctx.kdBorder,
                                  valueColor: const AlwaysStoppedAnimation<Color>(
                                    KaudalColors.sky,
                                  ),
                                ),
                                LinearProgressIndicator(
                                  value: pocket.progress,
                                  minHeight: 8,
                                  backgroundColor: Colors.transparent,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    pocketColor,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 6),
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      value: registerTx,
                      onChanged: (v) =>
                          setModalState(() => registerTx = v ?? true),
                      title: Text(
                        'Reflejar también en Movimientos',
                        style: TextStyle(
                          fontSize: 13,
                          color: ctx.kdTextSecondary,
                        ),
                      ),
                    ),

                    const SizedBox(height: 10),
                    FilledButton(
                      onPressed: currentAmt > 0
                          ? () => Navigator.of(ctx).pop(currentAmt)
                          : null,
                      child: const Text('Continuar'),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    customCtrl.dispose();

    if (added != null && added > 0 && mounted) {
      await context.read<FinanceProvider>().adjustPocket(
            pocket: pocket,
            deltaAmount: added,
            registerAsTransaction: registerTx,
          );
      if (mounted) {
        setState(() => _lastAddedAmount = added);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<FinanceProvider>();
    final pocket =
        provider.pockets.where((p) => p.id == widget.pocketId).firstOrNull;

    if (pocket == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Meta de ahorro')),
        body: const Center(child: Text('Bolsillo no encontrado.')),
      );
    }

    final color = parseHexColor(pocket.colorHex);
    final pct = (pocket.progress * 100).round();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Meta de ahorro'),
        actions: [
          IconButton(
            tooltip: 'Editar bolsillo',
            onPressed: () => showPocketFormSheet(context, existing: pocket),
            icon: const Icon(Icons.edit_outlined),
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 22),
          child: Column(
            children: [
              const Spacer(),
              // Ilustración limpia estilo Magpie con paleta Kaudal
              Container(
                width: 126,
                height: 126,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      color.withValues(alpha: 0.16),
                      KaudalColors.sky.withValues(alpha: 0.18),
                    ],
                  ),
                ),
                child: Center(
                  child: Container(
                    width: 82,
                    height: 82,
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: color.withValues(alpha: 0.30),
                          blurRadius: 22,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: Icon(
                      _lastAddedAmount != null
                          ? Icons.celebration_rounded
                          : Icons.savings_rounded,
                      color: KaudalColors.white,
                      size: 40,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 28),

              // Tarjeta principal de la meta (fiel a Magpie Savings Goal)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: context.kdCard,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: context.kdBorder),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                pocket.name,
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              Text(
                                'Bolsillo en ${pocket.currency}',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: context.kdTextMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 11,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: color.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Text(
                            '$pct%',
                            style: TextStyle(
                              color: color,
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    RichText(
                      text: TextSpan(
                        children: [
                          TextSpan(
                            text: KaudalFormatters.formatMoney(
                              pocket.currentAmount,
                              pocket.currency,
                              hidden: provider.hideBalance,
                            ),
                            style: TextStyle(
                              fontSize: 26,
                              fontWeight: FontWeight.w800,
                              color: context.kdTextPrimary,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                          TextSpan(
                            text:
                                '  de ${KaudalFormatters.formatMoney(pocket.targetAmount, pocket.currency, hidden: provider.hideBalance)}',
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w500,
                              color: context.kdTextMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: pocket.progress,
                        minHeight: 9,
                        backgroundColor: context.kdSurfaceMuted,
                        valueColor: AlwaysStoppedAnimation<Color>(color),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      pocket.isCompleted
                          ? '¡Meta alcanzada!'
                          : 'Faltan ${KaudalFormatters.formatMoney(pocket.remainingAmount, pocket.currency, hidden: provider.hideBalance)}',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: pocket.isCompleted
                            ? KaudalColors.emerald
                            : context.kdTextSecondary,
                      ),
                    ),
                  ],
                ),
              ),

              const Spacer(),

              if (_lastAddedAmount != null) ...[
                Text(
                  '¡Ahorro registrado!',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 4),
                Text(
                  'Excelente: sumaste ${KaudalFormatters.formatMoney(_lastAddedAmount!, pocket.currency)} a ${pocket.name}.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => _openQuickSaveSheet(pocket),
                        child: const Text('Ahorrar más'),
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
              ] else ...[
                Text(
                  'Aparta un poco hoy para acercarte a tu meta.',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: context.kdTextMuted,
                  ),
                ),
                const SizedBox(height: 14),
                FilledButton(
                  onPressed: () => _openQuickSaveSheet(pocket),
                  child: const Text('Ahorrar dinero'),
                ),
                if (pocket.currentAmount > 0) ...[
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: () => showPocketAdjustDialog(
                      context,
                      pocket: pocket,
                      isDeposit: false,
                    ),
                    child: const Text('Retirar fondos'),
                  ),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }
}
