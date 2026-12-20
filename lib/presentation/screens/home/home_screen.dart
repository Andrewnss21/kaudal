import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/services/currency_converter.dart';
import '../../../core/theme/kaudal_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../domain/entities/debt.dart';
import '../../../domain/entities/finance_transaction.dart';
import '../../providers/finance_provider.dart';
import '../../widgets/balance_sparkline.dart';
import '../../widgets/currency_pill_selector.dart';
import '../../widgets/kaudal_logo.dart';
import '../accounts/accounts_screen.dart';
import '../calculator/fx_calculator_screen.dart';
import '../menu/backup_export_screen.dart';
import '../plan/debt_detail_sheet.dart';
import '../transactions/transactions_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.onOpenPlanTab,
    required this.onOpenMenuTab,
  });

  final ValueChanged<int> onOpenPlanTab;
  final VoidCallback onOpenMenuTab;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<FinanceProvider>();
    final user = provider.currentUser;
    final now = DateTime.now();
    final month = DateTime(now.year, now.month);

    final totalDisplay = provider.totalBalanceInDisplayCurrency;
    final deltaDisplay = provider.deltaVsLastMonthDisplay;
    final monthIncomeDisplay =
        provider.convertUsdToDisplay(provider.monthlyIncomeUsd(month));
    final monthExpenseDisplay =
        provider.convertUsdToDisplay(provider.monthlyExpenseUsd(month));

    final vesBalance = provider.nativeBalanceForCurrency('VES');
    final usdBalance = provider.nativeBalanceForCurrency('USD');
    final usdtBalance = provider.nativeBalanceForCurrency('USDT');

    final vesAsUsd =
        CurrencyConverter.toUsd(vesBalance, 'VES', provider.fxRates);
    final usdtAsUsd =
        CurrencyConverter.toUsd(usdtBalance, 'USDT', provider.fxRates);

    final antReport7d = provider.antReport(windowDays: 7);
    final upcomingInstallments = provider.upcomingInstallments;

    return RefreshIndicator(
      onRefresh: provider.refreshAll,
      color: KaudalColors.electricBlue,
      child: ListView(
        padding: const EdgeInsets.only(bottom: 108),
        children: [
          // HERO NAVY ESTILO RIAL CON IDENTIDAD KAUDAL (#030B1E + #0066FF)
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xFF06163A),
                  KaudalColors.navy,
                ],
              ),
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
            ),
            child: SafeArea(
              bottom: false,
              child: Column(
                children: [
                  // Top Bar: Avatar inicial + Logo Kaudal + Botones rápidos
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 10, 18, 10),
                    child: Row(
                      children: [
                        InkWell(
                          onTap: onOpenMenuTab,
                          borderRadius: BorderRadius.circular(24),
                          child: Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: const LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [
                                  KaudalColors.navyElevated,
                                  KaudalColors.electricBlue,
                                ],
                              ),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.18),
                              ),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              KaudalFormatters.initials(user?.fullName ?? 'KD'),
                              style: const TextStyle(
                                color: KaudalColors.white,
                                fontWeight: FontWeight.w800,
                                fontSize: 14,
                              ),
                            ),
                          ),
                        ),
                        const Spacer(),
                        const KaudalLogo(darkSurface: true, size: 24),
                        const Spacer(),
                        _HeroIconButton(
                          icon: Icons.currency_exchange_rounded,
                          tooltip: 'Calculadora y tasas FX',
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => const FxCalculatorScreen(),
                              ),
                            );
                          },
                        ),
                        const SizedBox(width: 8),
                        _HeroIconButton(
                          icon: Icons.download_outlined,
                          tooltip: 'Respaldo CSV / JSON',
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => const BackupExportScreen(),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 10),

                  // Etiqueta Mi balance + ojo privacidad
                  InkWell(
                    onTap: provider.toggleHideBalance,
                    borderRadius: BorderRadius.circular(16),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Mi balance',
                            style: TextStyle(
                              color: KaudalColors.white.withValues(alpha: 0.72),
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Icon(
                            provider.hideBalance
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                            size: 16,
                            color: KaudalColors.white.withValues(alpha: 0.72),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 4),

                  // Cifra principal tabular
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        KaudalFormatters.formatMoney(
                          totalDisplay,
                          provider.displayCurrency,
                          hidden: provider.hideBalance,
                        ),
                        style: const TextStyle(
                          color: KaudalColors.white,
                          fontSize: 42,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -1.4,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 6),

                  // Delta vs mes pasado
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        deltaDisplay >= 0
                            ? Icons.arrow_upward_rounded
                            : Icons.arrow_downward_rounded,
                        size: 14,
                        color: deltaDisplay >= 0
                            ? KaudalColors.emerald
                            : KaudalColors.rose,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '${KaudalFormatters.formatMoney(deltaDisplay.abs(), provider.displayCurrency, hidden: provider.hideBalance)} vs mes pasado',
                        style: TextStyle(
                          color: deltaDisplay >= 0
                              ? KaudalColors.emerald
                              : KaudalColors.rose,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 4),

                  // Tasa vigente
                  InkWell(
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const FxCalculatorScreen(),
                        ),
                      );
                    },
                    child: Text(
                      provider.displayCurrency == 'USDT'
                          ? KaudalFormatters.formatRate(
                              provider.fxRates.usdtToVes,
                              'USDT',
                            )
                          : KaudalFormatters.formatRate(
                              provider.fxRates.usdToVes,
                              'USD',
                            ),
                      style: TextStyle(
                        color: KaudalColors.white.withValues(alpha: 0.65),
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Pills USD | VES | USDT
                  CurrencyPillSelector(
                    selectedCurrency: provider.displayCurrency,
                    onSelected: provider.setDisplayCurrency,
                    darkSurface: true,
                  ),

                  const SizedBox(height: 16),

                  // Línea de tendencia sparkline estilo Rial
                  BalanceSparkline(
                    points: provider.balanceSparklinePoints,
                    height: 44,
                    lineColor: KaudalColors.sky,
                  ),
                  const SizedBox(height: 12),
                ],
              ),
            ),
          ),

          const SizedBox(height: 20),

          // Fila de 4 accesos rápidos circulares (fiel a Rial)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _QuickActionCircle(
                  icon: Icons.calculate_outlined,
                  label: 'Calculadora',
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const FxCalculatorScreen(),
                      ),
                    );
                  },
                ),
                _QuickActionCircle(
                  icon: Icons.swap_vert_rounded,
                  label: 'Movimientos',
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const TransactionsScreen(),
                      ),
                    );
                  },
                ),
                _QuickActionCircle(
                  icon: Icons.account_balance_wallet_outlined,
                  label: 'Cuentas',
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const AccountsScreen(),
                      ),
                    );
                  },
                ),
                _QuickActionCircle(
                  icon: Icons.receipt_long_outlined,
                  label: 'Deudas',
                  onTap: () => onOpenPlanTab(0),
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // Tarjetas Ingresos / Egresos del mes (fiel a Rial)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Row(
              children: [
                Expanded(
                  child: _HomeFlowCard(
                    title: 'Ingresos',
                    amount: KaudalFormatters.formatMoney(
                      monthIncomeDisplay,
                      provider.displayCurrency,
                      hidden: provider.hideBalance,
                    ),
                    icon: Icons.arrow_upward_rounded,
                    color: KaudalColors.emerald,
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const TransactionsScreen(
                            initialTypeFilter: TransactionType.income,
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _HomeFlowCard(
                    title: 'Egresos',
                    amount: KaudalFormatters.formatMoney(
                      monthExpenseDisplay,
                      provider.displayCurrency,
                      hidden: provider.hideBalance,
                    ),
                    icon: Icons.arrow_downward_rounded,
                    color: KaudalColors.rose,
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const TransactionsScreen(
                            initialTypeFilter: TransactionType.expense,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          // Banner inteligente: Radar de Gastos Hormiga (7 días)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: InkWell(
              onTap: () => onOpenPlanTab(2),
              borderRadius: BorderRadius.circular(18),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
                decoration: BoxDecoration(
                  color: antReport7d.hasAlerts
                      ? KaudalColors.electricBlueSoft
                      : KaudalColors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: antReport7d.hasAlerts
                        ? KaudalColors.electricBlue.withValues(alpha: 0.3)
                        : KaudalColors.border,
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: KaudalColors.electricBlue.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: const Icon(
                        Icons.radar_rounded,
                        color: KaudalColors.electricBlue,
                        size: 19,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Radar de gastos hormiga (7d)',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: KaudalColors.navy,
                            ),
                          ),
                          Text(
                            antReport7d.hasAlerts
                                ? '${antReport7d.transactionCount} compras · ${KaudalFormatters.formatMoney(provider.convertUsdToDisplay(antReport7d.totalUsd), provider.displayCurrency, hidden: provider.hideBalance)}'
                                : 'Sin fugas pequeñas esta semana',
                            style: const TextStyle(
                              fontSize: 12,
                              color: KaudalColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.chevron_right_rounded,
                      color: KaudalColors.electricBlue,
                    ),
                  ],
                ),
              ),
            ),
          ),

          const SizedBox(height: 24),

          // Sección "Mis balances" (Carrusel horizontal fiel a Rial)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Row(
              children: [
                Text(
                  'Mis balances',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const Spacer(),
                TextButton(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const AccountsScreen(),
                      ),
                    );
                  },
                  child: const Text('Ver todos'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 158,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 18),
              children: [
                _CurrencyBalanceCard(
                  title: 'Bolívares',
                  badgeLabel: 'Bs',
                  badgeColor: KaudalColors.amber,
                  primaryAmount: KaudalFormatters.formatMoney(
                    vesBalance,
                    'VES',
                    hidden: provider.hideBalance,
                  ),
                  subtitleAmount:
                      '≈ ${KaudalFormatters.formatMoney(vesAsUsd, 'USD', hidden: provider.hideBalance)}',
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const AccountsScreen(
                          initialCurrencyFilter: 'VES',
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(width: 12),
                _CurrencyBalanceCard(
                  title: 'Dólares',
                  badgeLabel: '\$',
                  badgeColor: KaudalColors.electricBlue,
                  primaryAmount: KaudalFormatters.formatMoney(
                    usdBalance,
                    'USD',
                    hidden: provider.hideBalance,
                  ),
                  subtitleAmount:
                      '≈ ${KaudalFormatters.formatMoney(usdBalance * provider.fxRates.usdToVes, 'VES', hidden: provider.hideBalance)}',
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const AccountsScreen(
                          initialCurrencyFilter: 'USD',
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(width: 12),
                _CurrencyBalanceCard(
                  title: 'USDT',
                  badgeLabel: '₮',
                  badgeColor: KaudalColors.emerald,
                  primaryAmount: KaudalFormatters.formatMoney(
                    usdtBalance,
                    'USDT',
                    hidden: provider.hideBalance,
                  ),
                  subtitleAmount:
                      '≈ ${KaudalFormatters.formatMoney(usdtAsUsd, 'USD', hidden: provider.hideBalance)}',
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const AccountsScreen(
                          initialCurrencyFilter: 'USDT',
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),

          // Próximas cuotas (si existen)
          if (upcomingInstallments.isNotEmpty) ...[
            const SizedBox(height: 24),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: Row(
                children: [
                  Text(
                    'Próximas cuotas',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: () => onOpenPlanTab(0),
                    child: const Text('Gestionar'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: Container(
                decoration: BoxDecoration(
                  color: KaudalColors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: KaudalColors.border),
                ),
                child: Column(
                  children: [
                    for (int i = 0; i < upcomingInstallments.length; i++) ...[
                      if (i > 0) const Divider(indent: 16, endIndent: 16),
                      Builder(
                        builder: (ctx) {
                          final inst = upcomingInstallments[i];
                          final debt = provider.debts
                              .where((d) => d.id == inst.debtId)
                              .firstOrNull;
                          if (debt == null) return const SizedBox.shrink();
                          final isPayable =
                              debt.direction == DebtDirection.payable;
                          return ListTile(
                            onTap: () => showDebtDetailSheet(context, debt.id),
                            leading: CircleAvatar(
                              radius: 18,
                              backgroundColor: isPayable
                                  ? KaudalColors.roseSoft
                                  : KaudalColors.emeraldSoft,
                              child: Icon(
                                isPayable
                                    ? Icons.north_east_rounded
                                    : Icons.south_west_rounded,
                                size: 17,
                                color: isPayable
                                    ? KaudalColors.rose
                                    : KaudalColors.emerald,
                              ),
                            ),
                            title: Text(
                              '${debt.title} · Cuota #${inst.installmentNumber}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 14,
                              ),
                            ),
                            subtitle: Text(
                              '${debt.counterparty} · Vence ${KaudalFormatters.formatShortDate(inst.dueDate)}',
                              style: TextStyle(
                                fontSize: 12,
                                color: inst.isOverdue
                                    ? KaudalColors.rose
                                    : KaudalColors.textMuted,
                              ),
                            ),
                            trailing: Text(
                              KaudalFormatters.formatMoney(
                                inst.remainingAmount,
                                debt.currency,
                                hidden: provider.hideBalance,
                              ),
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 14,
                                color: KaudalColors.navy,
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],

          // Bolsillos de ahorro preview
          if (provider.pockets.isNotEmpty) ...[
            const SizedBox(height: 24),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: Row(
                children: [
                  Text(
                    'Bolsillos de ahorro',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: () => onOpenPlanTab(1),
                    child: const Text('Ver todos'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: Column(
                children: provider.pockets.take(2).map((pocket) {
                  return InkWell(
                    onTap: () => onOpenPlanTab(1),
                    borderRadius: BorderRadius.circular(18),
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: KaudalColors.white,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: KaudalColors.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  pocket.name,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: KaudalColors.navy,
                                  ),
                                ),
                              ),
                              Text(
                                '${KaudalFormatters.formatMoney(pocket.currentAmount, pocket.currency, hidden: provider.hideBalance)} / ${KaudalFormatters.formatMoney(pocket.targetAmount, pocket.currency, hidden: provider.hideBalance)}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: KaudalColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: LinearProgressIndicator(
                              value: pocket.progress,
                              minHeight: 7,
                              backgroundColor: KaudalColors.surfaceMuted,
                              valueColor: const AlwaysStoppedAnimation<Color>(
                                KaudalColors.electricBlue,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _HeroIconButton extends StatelessWidget {
  const _HeroIconButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.10),
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
          ),
          child: Icon(icon, color: KaudalColors.white, size: 20),
        ),
      ),
    );
  }
}

class _QuickActionCircle extends StatelessWidget {
  const _QuickActionCircle({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: SizedBox(
        width: 78,
        child: Column(
          children: [
            Container(
              width: 58,
              height: 58,
              decoration: BoxDecoration(
                color: KaudalColors.white,
                shape: BoxShape.circle,
                border: Border.all(color: KaudalColors.border),
              ),
              child: Icon(icon, color: KaudalColors.navy, size: 24),
            ),
            const SizedBox(height: 8),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: KaudalColors.navy,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HomeFlowCard extends StatelessWidget {
  const _HomeFlowCard({
    required this.title,
    required this.amount,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final String title;
  final String amount;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: KaudalColors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: KaudalColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, color: KaudalColors.white, size: 16),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: KaudalColors.navy,
                    ),
                  ),
                ),
                const Icon(
                  Icons.chevron_right_rounded,
                  size: 18,
                  color: KaudalColors.textMuted,
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              amount,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w800,
                color: KaudalColors.navy,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CurrencyBalanceCard extends StatelessWidget {
  const _CurrencyBalanceCard({
    required this.title,
    required this.badgeLabel,
    required this.badgeColor,
    required this.primaryAmount,
    required this.subtitleAmount,
    required this.onTap,
  });

  final String title;
  final String badgeLabel;
  final Color badgeColor;
  final String primaryAmount;
  final String subtitleAmount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(22),
      child: Container(
        width: 210,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: KaudalColors.white,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: KaudalColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: badgeColor,
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    badgeLabel,
                    style: const TextStyle(
                      color: KaudalColors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 12,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: KaudalColors.navy,
                  ),
                ),
              ],
            ),
            const Spacer(),
            Text(
              primaryAmount,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: KaudalColors.navy,
                letterSpacing: -0.4,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(height: 2),
            Text(
              subtitleAmount,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12,
                color: KaudalColors.textMuted,
              ),
            ),
            const SizedBox(height: 10),
            const Divider(),
            const SizedBox(height: 8),
            const Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Detalles',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: KaudalColors.textSecondary,
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 18,
                  color: KaudalColors.textMuted,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
