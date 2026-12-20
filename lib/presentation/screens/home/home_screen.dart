import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/categories.dart';
import '../../../core/services/currency_converter.dart';
import '../../../core/theme/kaudal_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../domain/entities/debt.dart';
import '../../../domain/entities/finance_transaction.dart';
import '../../../domain/entities/installment.dart';
import '../../../domain/entities/savings_pocket.dart';
import '../../providers/finance_provider.dart';
import '../../widgets/interactive_currency_deck.dart';
import '../../widgets/kaudal_logo.dart';
import '../../widgets/magpie_widgets.dart';
import '../accounts/accounts_screen.dart';
import '../calculator/fx_calculator_screen.dart';
import '../menu/backup_export_screen.dart';
import '../plan/debt_detail_sheet.dart';
import '../plan/pocket_detail_screen.dart';
import '../transactions/transaction_form_sheet.dart';

/// Pantalla de Inicio estilo Magpie optimizada con [Selector] por sección:
/// - Evita rebuilds completos del árbol al intercambiar tarjetas del mazo o cambiar de moneda.
/// - Mazo interactivo multimoneda (USD / VES / USDT) con transición física al frente.
/// - Scroll con [BouncingScrollPhysics] y padding inferior amplio para la barra flotante.
class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.onOpenActivityTab,
    required this.onOpenPlanTab,
    required this.onOpenMenuTab,
  });

  final VoidCallback onOpenActivityTab;
  final ValueChanged<int> onOpenPlanTab;
  final VoidCallback onOpenMenuTab;

  @override
  Widget build(BuildContext context) {
    final provider = context.read<FinanceProvider>();

    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        onRefresh: provider.refreshAll,
        color: KaudalColors.electricBlue,
        child: ListView(
          physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 124),
          children: [
            // Cabecera compacta aislada con Selector
            _HomeHeader(onOpenMenuTab: onOpenMenuTab),

            const SizedBox(height: 16),

            // Mazo interactivo multimoneda (USD / VES / USDT) con intercambio físico
            _HomeCurrencyDeckSection(
              onAddPressed: () => showTransactionFormSheet(context),
            ),

            const SizedBox(height: 14),

            // Barra estática de 4 accesos circulares (nunca se reconstruye al cambiar moneda)
            RepaintBoundary(
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
                decoration: BoxDecoration(
                  color: context.kdCard,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: context.kdBorder),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _QuickCircleAction(
                      icon: Icons.north_east_rounded,
                      label: 'Registrar',
                      onTap: () => showTransactionFormSheet(context),
                    ),
                    _QuickCircleAction(
                      icon: Icons.currency_exchange_rounded,
                      label: 'Tasa FX',
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const FxCalculatorScreen(),
                        ),
                      ),
                    ),
                    _QuickCircleAction(
                      icon: Icons.account_balance_wallet_outlined,
                      label: 'Cuentas',
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const AccountsScreen(),
                        ),
                      ),
                    ),
                    _QuickCircleAction(
                      icon: Icons.receipt_long_outlined,
                      label: 'Deudas',
                      onTap: () => onOpenPlanTab(0),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 12),

            // Tarjeta compacta Radar Hormiga (7d)
            _HomeAntRadarBanner(onOpenRadar: () => onOpenPlanTab(2)),

            const SizedBox(height: 12),

            // Resumen mensual compacto Ingresos / Egresos
            _HomeMonthlyStatsRow(onOpenActivityTab: onOpenActivityTab),

            const SizedBox(height: 20),

            // Movimientos recientes
            _HomeRecentTransactionsSection(
              onOpenActivityTab: onOpenActivityTab,
            ),

            const SizedBox(height: 20),

            // Mis balances por moneda (carrusel horizontal con BouncingScrollPhysics)
            const _HomeCurrencyBalancesCarousel(),

            // Próximas cuotas (si existen)
            _HomeUpcomingInstallmentsSection(
              onManageDebts: () => onOpenPlanTab(0),
            ),

            // Metas y bolsillos (si existen)
            _HomePocketsPreviewSection(
              onViewAllPockets: () => onOpenPlanTab(1),
            ),

            const SizedBox(height: 8),
            Align(
              alignment: Alignment.center,
              child: TextButton.icon(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const BackupExportScreen(),
                  ),
                ),
                icon: const Icon(Icons.download_outlined, size: 16),
                label: const Text('Exportar respaldo local CSV / JSON'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HomeHeader extends StatelessWidget {
  const _HomeHeader({required this.onOpenMenuTab});

  final VoidCallback onOpenMenuTab;

  @override
  Widget build(BuildContext context) {
    return Selector<FinanceProvider, ({String fullName, String rateLabel})>(
      selector: (_, p) => (
        fullName: p.currentUser?.fullName ?? 'Kaudal',
        rateLabel: p.displayCurrency == 'USDT'
            ? KaudalFormatters.formatRate(p.fxRates.usdtToVes, 'USDT')
            : KaudalFormatters.formatRate(p.fxRates.usdToVes, 'USD'),
      ),
      builder: (context, data, _) {
        final firstName = data.fullName.trim().split(' ').first;
        return Row(
          children: [
            const KaudalLogo(size: 36, showWordmark: false),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Hola, $firstName',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: context.kdTextPrimary,
                      letterSpacing: -0.45,
                    ),
                  ),
                  Text(
                    data.rateLabel,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: context.kdTextSecondary,
                    ),
                  ),
                ],
              ),
            ),
            MagpieCircleButton(
              icon: Icons.calculate_outlined,
              tooltip: 'Calculadora FX',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const FxCalculatorScreen(),
                ),
              ),
            ),
            const SizedBox(width: 8),
            InkWell(
              onTap: onOpenMenuTab,
              borderRadius: BorderRadius.circular(22),
              child: Container(
                width: 42,
                height: 42,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      KaudalColors.navy,
                      KaudalColors.electricBlue,
                    ],
                  ),
                ),
                alignment: Alignment.center,
                child: Text(
                  KaudalFormatters.initials(data.fullName),
                  style: const TextStyle(
                    color: KaudalColors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 13.5,
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _HomeCurrencyDeckSection extends StatelessWidget {
  const _HomeCurrencyDeckSection({required this.onAddPressed});

  final VoidCallback onAddPressed;

  @override
  Widget build(BuildContext context) {
    final provider = context.read<FinanceProvider>();

    return Selector<
        FinanceProvider,
        ({
          String currency,
          double totalDisplay,
          double deltaDisplay,
          double usdBalance,
          double vesBalance,
          double usdtBalance,
          double usdToVes,
          double usdtToVes,
          bool hideBalance,
          String userName,
        })>(
      selector: (_, p) => (
        currency: p.displayCurrency,
        totalDisplay: p.totalBalanceInDisplayCurrency,
        deltaDisplay: p.deltaVsLastMonthDisplay,
        usdBalance: p.nativeBalanceForCurrency('USD'),
        vesBalance: p.nativeBalanceForCurrency('VES'),
        usdtBalance: p.nativeBalanceForCurrency('USDT'),
        usdToVes: p.fxRates.usdToVes,
        usdtToVes: p.fxRates.usdtToVes,
        hideBalance: p.hideBalance,
        userName: p.currentUser?.fullName ?? 'Kaudal',
      ),
      builder: (context, data, _) {
        return InteractiveCurrencyDeck(
          activeCurrency: data.currency,
          totalDisplayBalance: data.totalDisplay,
          deltaDisplay: data.deltaDisplay,
          usdBalance: data.usdBalance,
          vesBalance: data.vesBalance,
          usdtBalance: data.usdtBalance,
          usdToVesRate: data.usdToVes,
          usdtToVesRate: data.usdtToVes,
          hideBalance: data.hideBalance,
          userName: data.userName,
          onCurrencySelected: provider.setDisplayCurrency,
          onToggleHide: provider.toggleHideBalance,
          onAddPressed: onAddPressed,
          onOpenAccounts: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => const AccountsScreen(),
            ),
          ),
        );
      },
    );
  }
}

class _HomeAntRadarBanner extends StatelessWidget {
  const _HomeAntRadarBanner({required this.onOpenRadar});

  final VoidCallback onOpenRadar;

  @override
  Widget build(BuildContext context) {
    return Selector<
        FinanceProvider,
        ({
          bool hasAlerts,
          int count,
          String formattedTotal,
        })>(
      selector: (_, p) {
        final report = p.antReport(windowDays: 7);
        return (
          hasAlerts: report.hasAlerts,
          count: report.transactionCount,
          formattedTotal: KaudalFormatters.formatMoney(
            p.convertUsdToDisplay(report.totalUsd),
            p.displayCurrency,
            hidden: p.hideBalance,
          ),
        );
      },
      builder: (context, data, _) {
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: context.kdCard,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: context.kdBorder),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: context.kdPrimarySoft,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.radar_rounded,
                  color: KaudalColors.electricBlue,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Radar Hormiga (7 días)',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: context.kdTextPrimary,
                      ),
                    ),
                    Text(
                      data.hasAlerts
                          ? '${data.count} compras · ${data.formattedTotal}'
                          : 'Sin fugas pequeñas detectadas esta semana',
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
              InkWell(
                onTap: onOpenRadar,
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: context.isDarkMode
                        ? KaudalColors.electricBlue
                        : KaudalColors.navy,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    'Abrir',
                    style: TextStyle(
                      color: KaudalColors.white,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _HomeMonthlyStatsRow extends StatelessWidget {
  const _HomeMonthlyStatsRow({required this.onOpenActivityTab});

  final VoidCallback onOpenActivityTab;

  @override
  Widget build(BuildContext context) {
    return Selector<FinanceProvider, ({String incomeText, String expenseText})>(
      selector: (_, p) {
        final now = DateTime.now();
        final month = DateTime(now.year, now.month);
        return (
          incomeText: KaudalFormatters.formatMoney(
            p.convertUsdToDisplay(p.monthlyIncomeUsd(month)),
            p.displayCurrency,
            hidden: p.hideBalance,
          ),
          expenseText: KaudalFormatters.formatMoney(
            p.convertUsdToDisplay(p.monthlyExpenseUsd(month)),
            p.displayCurrency,
            hidden: p.hideBalance,
          ),
        );
      },
      builder: (context, data, _) {
        return Row(
          children: [
            Expanded(
              child: _MiniStatCard(
                label: 'Ingresos del mes',
                amount: data.incomeText,
                accent: KaudalColors.emerald,
                icon: Icons.arrow_upward_rounded,
                onTap: onOpenActivityTab,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _MiniStatCard(
                label: 'Egresos del mes',
                amount: data.expenseText,
                accent: KaudalColors.rose,
                icon: Icons.arrow_downward_rounded,
                onTap: onOpenActivityTab,
              ),
            ),
          ],
        );
      },
    );
  }
}

class _HomeRecentTransactionsSection extends StatelessWidget {
  const _HomeRecentTransactionsSection({required this.onOpenActivityTab});

  final VoidCallback onOpenActivityTab;

  @override
  Widget build(BuildContext context) {
    return Selector<
        FinanceProvider,
        ({List<FinanceTransaction> recent, bool hideBalance})>(
      selector: (_, p) => (
        recent: p.transactions.take(5).toList(),
        hideBalance: p.hideBalance,
      ),
      builder: (context, data, _) {
        return Column(
          children: [
            Row(
              children: [
                Text(
                  'Movimientos recientes',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const Spacer(),
                TextButton(
                  onPressed: onOpenActivityTab,
                  child: const Text('Ver todos'),
                ),
              ],
            ),
            const SizedBox(height: 6),
            if (data.recent.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: context.kdCard,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: context.kdBorder),
                ),
                child: Column(
                  children: [
                    Icon(
                      Icons.receipt_long_outlined,
                      size: 28,
                      color: context.kdTextMuted,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Sin movimientos aún',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Toca "+ Agregar" en tu tarjeta para registrar tu primer ingreso o gasto.',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ],
                ),
              )
            else
              Container(
                decoration: BoxDecoration(
                  color: context.kdCard,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: context.kdBorder),
                ),
                child: Column(
                  children: [
                    for (int i = 0; i < data.recent.length; i++) ...[
                      if (i > 0) const Divider(indent: 68, endIndent: 16),
                      _MagpieRecentTxRow(
                        tx: data.recent[i],
                        hideBalance: data.hideBalance,
                        onTap: () => showTransactionFormSheet(
                          context,
                          existing: data.recent[i],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}

class _HomeCurrencyBalancesCarousel extends StatelessWidget {
  const _HomeCurrencyBalancesCarousel();

  @override
  Widget build(BuildContext context) {
    return Selector<
        FinanceProvider,
        ({
          double usd,
          double ves,
          double usdt,
          double usdToVes,
          double usdtToVes,
          bool hideBalance,
        })>(
      selector: (_, p) => (
        usd: p.nativeBalanceForCurrency('USD'),
        ves: p.nativeBalanceForCurrency('VES'),
        usdt: p.nativeBalanceForCurrency('USDT'),
        usdToVes: p.fxRates.usdToVes,
        usdtToVes: p.fxRates.usdtToVes,
        hideBalance: p.hideBalance,
      ),
      builder: (context, data, _) {
        final fx = context.read<FinanceProvider>().fxRates;
        return Column(
          children: [
            Row(
              children: [
                Text(
                  'Mis balances',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const Spacer(),
                TextButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const AccountsScreen(),
                    ),
                  ),
                  child: const Text('Ver cuentas'),
                ),
              ],
            ),
            const SizedBox(height: 6),
            SizedBox(
              height: 118,
              child: ListView(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                children: [
                  _MiniCurrencyCard(
                    code: 'USD',
                    title: 'Dólares',
                    amount: KaudalFormatters.formatMoney(
                      data.usd,
                      'USD',
                      hidden: data.hideBalance,
                    ),
                    equiv:
                        '≈ ${KaudalFormatters.formatMoney(data.usd * data.usdToVes, 'VES', hidden: data.hideBalance)}',
                    accent: KaudalColors.electricBlue,
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) =>
                            const AccountsScreen(initialCurrencyFilter: 'USD'),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  _MiniCurrencyCard(
                    code: 'VES',
                    title: 'Bolívares',
                    amount: KaudalFormatters.formatMoney(
                      data.ves,
                      'VES',
                      hidden: data.hideBalance,
                    ),
                    equiv:
                        '≈ ${KaudalFormatters.formatMoney(CurrencyConverter.toUsd(data.ves, 'VES', fx), 'USD', hidden: data.hideBalance)}',
                    accent: KaudalColors.amber,
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) =>
                            const AccountsScreen(initialCurrencyFilter: 'VES'),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  _MiniCurrencyCard(
                    code: 'USDT',
                    title: 'USDT',
                    amount: KaudalFormatters.formatMoney(
                      data.usdt,
                      'USDT',
                      hidden: data.hideBalance,
                    ),
                    equiv:
                        '≈ ${KaudalFormatters.formatMoney(CurrencyConverter.toUsd(data.usdt, 'USDT', fx), 'USD', hidden: data.hideBalance)}',
                    accent: KaudalColors.emerald,
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) =>
                            const AccountsScreen(initialCurrencyFilter: 'USDT'),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _HomeUpcomingInstallmentsSection extends StatelessWidget {
  const _HomeUpcomingInstallmentsSection({required this.onManageDebts});

  final VoidCallback onManageDebts;

  @override
  Widget build(BuildContext context) {
    return Selector<
        FinanceProvider,
        ({
          List<Installment> upcoming,
          List<Debt> debts,
          bool hideBalance,
        })>(
      selector: (_, p) => (
        upcoming: p.upcomingInstallments,
        debts: p.debts,
        hideBalance: p.hideBalance,
      ),
      builder: (context, data, _) {
        if (data.upcoming.isEmpty) return const SizedBox.shrink();
        return Column(
          children: [
            const SizedBox(height: 20),
            Row(
              children: [
                Text(
                  'Próximas cuotas',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const Spacer(),
                TextButton(
                  onPressed: onManageDebts,
                  child: const Text('Gestionar'),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Container(
              decoration: BoxDecoration(
                color: context.kdCard,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: context.kdBorder),
              ),
              child: Column(
                children: [
                  for (int i = 0; i < data.upcoming.length; i++) ...[
                    if (i > 0) const Divider(indent: 16, endIndent: 16),
                    Builder(
                      builder: (ctx) {
                        final inst = data.upcoming[i];
                        final debt = data.debts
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
                                ? context.kdRoseSoft
                                : context.kdEmeraldSoft,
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
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                              color: context.kdTextPrimary,
                            ),
                          ),
                          subtitle: Text(
                            '${debt.counterparty} · Vence ${KaudalFormatters.formatShortDate(inst.dueDate)}',
                            style: TextStyle(
                              fontSize: 12,
                              color: inst.isOverdue
                                  ? KaudalColors.rose
                                  : context.kdTextMuted,
                            ),
                          ),
                          trailing: Text(
                            KaudalFormatters.formatMoney(
                              inst.remainingAmount,
                              debt.currency,
                              hidden: data.hideBalance,
                            ),
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 14,
                              color: context.kdTextPrimary,
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _HomePocketsPreviewSection extends StatelessWidget {
  const _HomePocketsPreviewSection({required this.onViewAllPockets});

  final VoidCallback onViewAllPockets;

  @override
  Widget build(BuildContext context) {
    return Selector<
        FinanceProvider,
        ({List<SavingsPocket> pockets, bool hideBalance})>(
      selector: (_, p) => (
        pockets: p.pockets.take(2).toList(),
        hideBalance: p.hideBalance,
      ),
      builder: (context, data, _) {
        if (data.pockets.isEmpty) return const SizedBox.shrink();
        return Column(
          children: [
            const SizedBox(height: 20),
            Row(
              children: [
                Text(
                  'Metas y bolsillos',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const Spacer(),
                TextButton(
                  onPressed: onViewAllPockets,
                  child: const Text('Ver todos'),
                ),
              ],
            ),
            const SizedBox(height: 6),
            ...data.pockets.map((pocket) {
              final pct = (pocket.progress * 100).round();
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: InkWell(
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => PocketDetailScreen(pocketId: pocket.id),
                    ),
                  ),
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    padding: const EdgeInsets.all(15),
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
                            Expanded(
                              child: Text(
                                pocket.name,
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: context.kdTextPrimary,
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: context.kdPrimarySoft,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                '$pct%',
                                style: const TextStyle(
                                  color: KaudalColors.electricBlue,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '${KaudalFormatters.formatMoney(pocket.currentAmount, pocket.currency, hidden: data.hideBalance)} de ${KaudalFormatters.formatMoney(pocket.targetAmount, pocket.currency, hidden: data.hideBalance)}',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: context.kdTextSecondary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: LinearProgressIndicator(
                            value: pocket.progress,
                            minHeight: 7,
                            backgroundColor: context.kdSurfaceMuted,
                            valueColor: const AlwaysStoppedAnimation<Color>(
                              KaudalColors.electricBlue,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ],
        );
      },
    );
  }
}

class _QuickCircleAction extends StatelessWidget {
  const _QuickCircleAction({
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
      borderRadius: BorderRadius.circular(16),
      child: Column(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: context.kdSurfaceMuted,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: context.kdTextPrimary, size: 20),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: context.kdTextSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniStatCard extends StatelessWidget {
  const _MiniStatCard({
    required this.label,
    required this.amount,
    required this.accent,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final String amount;
  final Color accent;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.all(14),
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
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.14),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, color: accent, size: 14),
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: context.kdTextSecondary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 9),
            Text(
              amount,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 17,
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

class _MagpieRecentTxRow extends StatelessWidget {
  const _MagpieRecentTxRow({
    required this.tx,
    required this.hideBalance,
    required this.onTap,
  });

  final FinanceTransaction tx;
  final bool hideBalance;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cat = KaudalCategories.byName(tx.category, isIncome: tx.isIncome);
    final signedAmount = tx.isIncome ? tx.amount : -tx.amount;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: context.kdSurfaceMuted,
                shape: BoxShape.circle,
              ),
              child: Icon(cat.icon, color: cat.color, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tx.note.isNotEmpty ? tx.note : tx.category,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      color: context.kdTextPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${KaudalFormatters.formatDayMonth(tx.occurredAt)} · ${tx.accountName}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      color: context.kdTextMuted,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Text(
              KaudalFormatters.formatMoney(
                signedAmount,
                tx.currency,
                showSign: true,
                hidden: hideBalance,
              ),
              style: TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w800,
                color: tx.isIncome ? KaudalColors.emerald : context.kdTextPrimary,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniCurrencyCard extends StatelessWidget {
  const _MiniCurrencyCard({
    required this.code,
    required this.title,
    required this.amount,
    required this.equiv,
    required this.accent,
    required this.onTap,
  });

  final String code;
  final String title;
  final String amount;
  final String equiv;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        width: 164,
        padding: const EdgeInsets.all(14),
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
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: accent,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 7),
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: context.kdTextPrimary,
                  ),
                ),
                const Spacer(),
                Text(
                  code,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: context.kdTextMuted,
                  ),
                ),
              ],
            ),
            const Spacer(),
            Text(
              amount,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: context.kdTextPrimary,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(height: 2),
            Text(
              equiv,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                color: context.kdTextMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
