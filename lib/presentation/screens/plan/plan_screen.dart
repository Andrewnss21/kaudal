import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/kaudal_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/validators.dart';
import '../../../domain/entities/debt.dart';
import '../../providers/finance_provider.dart';
import '../../widgets/empty_state_card.dart';
import 'debt_detail_sheet.dart';
import 'debt_form_screen.dart';
import 'pocket_detail_screen.dart';
import 'pocket_form_sheet.dart';

/// Centro de planificación financiera de Kaudal:
/// 0 -> Deudas & Cuotas (Por pagar / Por cobrar + abonos parciales)
/// 1 -> Bolsillos de ahorro con barra de progreso
/// 2 -> Radar de Gastos Hormiga (7 y 30 días)
class PlanScreen extends StatefulWidget {
  const PlanScreen({
    super.key,
    this.initialTabIndex = 0,
    this.tabIndexListenable,
  });

  final int initialTabIndex;
  final ValueListenable<int>? tabIndexListenable;

  @override
  State<PlanScreen> createState() => _PlanScreenState();
}

class _PlanScreenState extends State<PlanScreen> {
  late int _sectionIndex;
  DebtDirection? _debtDirectionFilter;
  int _radarWindowDays = 30;

  @override
  void initState() {
    super.initState();
    _sectionIndex =
        (widget.tabIndexListenable?.value ?? widget.initialTabIndex).clamp(0, 2);
    widget.tabIndexListenable?.addListener(_onExternalTabChanged);
  }

  void _onExternalTabChanged() {
    final next = widget.tabIndexListenable?.value.clamp(0, 2) ?? 0;
    if (_sectionIndex != next && mounted) {
      setState(() => _sectionIndex = next);
    }
  }

  @override
  void dispose() {
    widget.tabIndexListenable?.removeListener(_onExternalTabChanged);
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant PlanScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.tabIndexListenable != widget.tabIndexListenable) {
      oldWidget.tabIndexListenable?.removeListener(_onExternalTabChanged);
      widget.tabIndexListenable?.addListener(_onExternalTabChanged);
    }
    if (oldWidget.initialTabIndex != widget.initialTabIndex) {
      setState(() => _sectionIndex = widget.initialTabIndex.clamp(0, 2));
    }
  }

  Future<void> _showEditThresholdDialog(double currentThreshold) async {
    final ctrl = TextEditingController(text: currentThreshold.toStringAsFixed(0));
    final formKey = GlobalKey<FormState>();

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Umbral de gasto hormiga'),
        content: Form(
          key: formKey,
          child: TextFormField(
            controller: ctrl,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            validator: (v) =>
                KaudalValidators.positiveAmount(v, label: 'El umbral'),
            decoration: const InputDecoration(
              labelText: 'Monto máximo en USD',
              hintText: 'Ej. 10',
              prefixText: '\$ ',
            ),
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
            child: const Text('Guardar'),
          ),
        ],
      ),
    );

    if (saved == true && mounted) {
      final val = KaudalValidators.parseAmount(ctrl.text);
      if (val != null && val > 0) {
        await context.read<FinanceProvider>().updateAntThreshold(val);
      }
    }
    ctrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<FinanceProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Planificación'),
        centerTitle: false,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 4, 18, 12),
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: context.kdSurfaceMuted,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: context.kdBorder),
              ),
              child: Row(
                children: [
                  _SegmentButton(
                    label: 'Deudas',
                    selected: _sectionIndex == 0,
                    onTap: () => setState(() => _sectionIndex = 0),
                  ),
                  _SegmentButton(
                    label: 'Bolsillos',
                    selected: _sectionIndex == 1,
                    onTap: () => setState(() => _sectionIndex = 1),
                  ),
                  _SegmentButton(
                    label: 'Radar Hormiga',
                    selected: _sectionIndex == 2,
                    onTap: () => setState(() => _sectionIndex = 2),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: switch (_sectionIndex) {
              0 => _buildDebtsTab(context, provider),
              1 => _buildPocketsTab(context, provider),
              _ => _buildRadarTab(context, provider),
            },
          ),
        ],
      ),
    );
  }

  Widget _buildDebtsTab(BuildContext context, FinanceProvider provider) {
    final debts = _debtDirectionFilter == null
        ? provider.debts
        : provider.debts
            .where((d) => d.direction == _debtDirectionFilter)
            .toList();

    final payablesDisplay =
        provider.convertUsdToDisplay(provider.totalPayablesUsd);
    final receivablesDisplay =
        provider.convertUsdToDisplay(provider.totalReceivablesUsd);

    return ListView(
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      padding: const EdgeInsets.fromLTRB(18, 4, 18, 124),
      children: [
        Row(
          children: [
            Expanded(
              child: _SummaryMetricCard(
                label: 'Por pagar',
                value: KaudalFormatters.formatMoney(
                  payablesDisplay,
                  provider.displayCurrency,
                  hidden: provider.hideBalance,
                ),
                accent: KaudalColors.rose,
                icon: Icons.north_east_rounded,
                selected: _debtDirectionFilter == DebtDirection.payable,
                onTap: () => setState(() {
                  _debtDirectionFilter =
                      _debtDirectionFilter == DebtDirection.payable
                          ? null
                          : DebtDirection.payable;
                }),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _SummaryMetricCard(
                label: 'Por cobrar',
                value: KaudalFormatters.formatMoney(
                  receivablesDisplay,
                  provider.displayCurrency,
                  hidden: provider.hideBalance,
                ),
                accent: KaudalColors.emerald,
                icon: Icons.south_west_rounded,
                selected: _debtDirectionFilter == DebtDirection.receivable,
                onTap: () => setState(() {
                  _debtDirectionFilter =
                      _debtDirectionFilter == DebtDirection.receivable
                          ? null
                          : DebtDirection.receivable;
                }),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),

        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const DebtFormScreen(
                        initialDirection: DebtDirection.payable,
                      ),
                    ),
                  );
                },
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('Deuda / Cuotas'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: FilledButton.icon(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const DebtFormScreen(
                        initialDirection: DebtDirection.receivable,
                      ),
                    ),
                  );
                },
                icon: const Icon(Icons.handshake_outlined, size: 18),
                label: const Text('Por cobrar'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),

        if (debts.isEmpty)
          EmptyStateCard(
            icon: Icons.receipt_long_rounded,
            title: 'Sin deudas ni cobros activos',
            subtitle:
                'Divide compras o préstamos en cuotas semanales, quincenales (15 días) o mensuales sin desfasar fechas, y registra abonos parciales.',
            actionLabel: 'Crear plan de cuotas',
            onAction: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const DebtFormScreen(),
                ),
              );
            },
          )
        else
          ...debts.map((debt) {
            final insts = provider.installmentsForDebt(debt.id);
            final paidCount = insts.where((i) => i.isPaid).length;
            final nextDue = insts.where((i) => !i.isPaid).firstOrNull;
            final isPayable = debt.direction == DebtDirection.payable;
            final badgeColor =
                isPayable ? KaudalColors.rose : KaudalColors.emerald;

            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: InkWell(
                onTap: () => showDebtDetailSheet(context, debt.id),
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: context.kdCard,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: context.kdBorder),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: badgeColor.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              debt.direction.label,
                              style: TextStyle(
                                color: badgeColor,
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            debt.frequency.label,
                            style: const TextStyle(
                              fontSize: 12,
                              color: KaudalColors.textMuted,
                            ),
                          ),
                          const Spacer(),
                          if (debt.isSettled)
                            Chip(
                              visualDensity: VisualDensity.compact,
                              label: const Text('Saldada'),
                              backgroundColor: context.kdEmeraldSoft,
                              labelStyle: const TextStyle(
                                color: KaudalColors.emerald,
                                fontWeight: FontWeight.w800,
                                fontSize: 11,
                              ),
                            )
                          else
                            Text(
                              '$paidCount/${insts.length} cuotas',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: context.kdTextPrimary,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  debt.title,
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    color: context.kdTextPrimary,
                                  ),
                                ),
                                Text(
                                  debt.counterparty,
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: context.kdTextSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                KaudalFormatters.formatMoney(
                                  debt.remainingAmount,
                                  debt.currency,
                                  hidden: provider.hideBalance,
                                ),
                                style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                  color: context.kdTextPrimary,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                              Text(
                                'de ${KaudalFormatters.formatMoney(debt.totalAmount, debt.currency, hidden: provider.hideBalance)}',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: context.kdTextMuted,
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
                          minHeight: 7,
                          backgroundColor: context.kdSurfaceMuted,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            debt.isSettled ? KaudalColors.emerald : badgeColor,
                          ),
                        ),
                      ),
                      if (nextDue != null) ...[
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Icon(
                              Icons.event_rounded,
                              size: 14,
                              color: nextDue.isOverdue
                                  ? KaudalColors.rose
                                  : KaudalColors.textMuted,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              'Próxima cuota #${nextDue.installmentNumber}: ${KaudalFormatters.formatShortDate(nextDue.dueDate)} (${KaudalFormatters.formatMoney(nextDue.remainingAmount, debt.currency)})',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: nextDue.isOverdue
                                    ? KaudalColors.rose
                                    : KaudalColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            );
          }),
      ],
    );
  }

  Widget _buildPocketsTab(BuildContext context, FinanceProvider provider) {
    final pockets = provider.pockets;

    return ListView(
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      padding: const EdgeInsets.fromLTRB(18, 4, 18, 124),
      children: [
        FilledButton.icon(
          onPressed: () => showPocketFormSheet(context),
          icon: const Icon(Icons.savings_outlined, size: 19),
          label: const Text('Crear bolsillo de ahorro'),
        ),
        const SizedBox(height: 16),
        if (pockets.isEmpty)
          EmptyStateCard(
            icon: Icons.savings_rounded,
            title: 'Aún no tienes bolsillos',
            subtitle:
                'Separa metas en USD, Bolívares o USDT con barra de progreso y aportes rápidos.',
            actionLabel: 'Crear mi primer bolsillo',
            onAction: () => showPocketFormSheet(context),
          )
        else
          ...pockets.map((pocket) {
            final color = parseHexColor(pocket.colorHex);
            final pct = (pocket.progress * 100).round();
            return InkWell(
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => PocketDetailScreen(pocketId: pocket.id),
                ),
              ),
              borderRadius: BorderRadius.circular(20),
              child: Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: context.kdCard,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: context.kdBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(13),
                        ),
                        child: Icon(Icons.savings_rounded, color: color),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              pocket.name,
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: context.kdTextPrimary,
                              ),
                            ),
                            Text(
                              'Meta: ${KaudalFormatters.formatMoney(pocket.targetAmount, pocket.currency, hidden: provider.hideBalance)}',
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
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          '$pct%',
                          style: TextStyle(
                            color: color,
                            fontWeight: FontWeight.w800,
                            fontSize: 13,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () =>
                            showPocketFormSheet(context, existing: pocket),
                        icon: const Icon(Icons.more_vert_rounded, size: 20),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    KaudalFormatters.formatMoney(
                      pocket.currentAmount,
                      pocket.currency,
                      hidden: provider.hideBalance,
                    ),
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: context.kdTextPrimary,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: pocket.progress,
                      minHeight: 8,
                      backgroundColor: context.kdSurfaceMuted,
                      valueColor: AlwaysStoppedAnimation<Color>(color),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size.fromHeight(40),
                          ),
                          onPressed: pocket.currentAmount <= 0
                              ? null
                              : () => showPocketAdjustDialog(
                                    context,
                                    pocket: pocket,
                                    isDeposit: false,
                                  ),
                          child: const Text('Retirar'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: FilledButton(
                          style: FilledButton.styleFrom(
                            minimumSize: const Size.fromHeight(40),
                            backgroundColor: color,
                          ),
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) =>
                                  PocketDetailScreen(pocketId: pocket.id),
                            ),
                          ),
                          child: const Text('+ Aportar'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            );
          }),
      ],
    );
  }

  Widget _buildRadarTab(BuildContext context, FinanceProvider provider) {
    final report = provider.antReport(windowDays: _radarWindowDays);
    final threshold = provider.currentUser?.antExpenseThresholdUsd ?? 10.0;
    final totalDisplay = provider.convertUsdToDisplay(report.totalUsd);
    final annualDisplay =
        provider.convertUsdToDisplay(report.projectedAnnualUsd);

    return ListView(
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      padding: const EdgeInsets.fromLTRB(18, 4, 18, 124),
      children: [
        // Hero card del Radar Hormiga
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: context.isDarkMode ? KaudalColors.darkSurface : KaudalColors.navy,
            borderRadius: BorderRadius.circular(24),
            border: context.isDarkMode
                ? Border.all(color: KaudalColors.darkBorder)
                : null,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: KaudalColors.amber.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.radar_rounded,
                      color: KaudalColors.amber,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      'Radar de Gastos Hormiga',
                      style: TextStyle(
                        color: KaudalColors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () => _showEditThresholdDialog(threshold),
                    child: Text(
                      '≤ \$${threshold.toStringAsFixed(0)}',
                      style: const TextStyle(
                        color: KaudalColors.sky,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                KaudalFormatters.formatMoney(
                  totalDisplay,
                  provider.displayCurrency,
                  hidden: provider.hideBalance,
                ),
                style: const TextStyle(
                  color: KaudalColors.white,
                  fontSize: 30,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.8,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${report.transactionCount} compras pequeñas en los últimos $_radarWindowDays días · Proyección anual: ${KaudalFormatters.formatMoney(annualDisplay, provider.displayCurrency, hidden: provider.hideBalance)}',
                style: TextStyle(
                  color: KaudalColors.white.withValues(alpha: 0.75),
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  ChoiceChip(
                    label: const Text('7 días'),
                    selected: _radarWindowDays == 7,
                    onSelected: (_) => setState(() => _radarWindowDays = 7),
                  ),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: const Text('30 días'),
                    selected: _radarWindowDays == 30,
                    onSelected: (_) => setState(() => _radarWindowDays = 30),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),

        if (!report.hasAlerts)
          const EmptyStateCard(
            icon: Icons.verified_rounded,
            title: 'Sin fugas hormiga detectadas',
            subtitle:
                'No tienes compras pequeñas repetitivas en este periodo. Cuando registres cafés, snacks o traslados frecuentes, aparecerán aquí.',
          )
        else ...[
          Text(
            'Patrones detectados (${report.groups.length})',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 10),
          ...report.groups.map(
            (group) => Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: context.kdCard,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: context.kdBorder),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    backgroundColor: context.kdAmberSoft,
                    child: Text(
                      '${group.count}x',
                      style: const TextStyle(
                        color: KaudalColors.amber,
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          group.label,
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                            color: context.kdTextPrimary,
                          ),
                        ),
                        Text(
                          '${group.category} · Promedio ${KaudalFormatters.formatMoney(group.averageUsd, 'USD')}',
                          style: TextStyle(
                            fontSize: 12,
                            color: context.kdTextMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    KaudalFormatters.formatMoney(
                      provider.convertUsdToDisplay(group.totalUsd),
                      provider.displayCurrency,
                      hidden: provider.hideBalance,
                    ),
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                      color: KaudalColors.rose,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _SegmentButton extends StatelessWidget {
  const _SegmentButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: selected ? context.kdCard : Colors.transparent,
            borderRadius: BorderRadius.circular(20),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: selected ? context.kdTextPrimary : context.kdTextMuted,
            ),
          ),
        ),
      ),
    );
  }
}

class _SummaryMetricCard extends StatelessWidget {
  const _SummaryMetricCard({
    required this.label,
    required this.value,
    required this.accent,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final String value;
  final Color accent;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: context.kdCard,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected ? accent : context.kdBorder,
            width: selected ? 1.6 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 16, color: accent),
                const SizedBox(width: 6),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: context.kdTextSecondary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: context.kdTextPrimary,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
