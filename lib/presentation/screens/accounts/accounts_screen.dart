import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/services/currency_converter.dart';
import '../../../core/theme/kaudal_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../providers/finance_provider.dart';
import '../../widgets/currency_pill_selector.dart';
import '../../widgets/donut_balance_chart.dart';
import '../transactions/transaction_form_sheet.dart';

/// Pantalla de Cuentas estilo Rial:
/// Filtro segmentado por moneda (Todas | Bs | USD | USDT), gráfico donut,
/// balance total con equivalencia instantánea y tarjetas por cuenta.
class AccountsScreen extends StatefulWidget {
  const AccountsScreen({super.key, this.initialCurrencyFilter});

  final String? initialCurrencyFilter;

  @override
  State<AccountsScreen> createState() => _AccountsScreenState();
}

class _AccountsScreenState extends State<AccountsScreen> {
  String _filter = 'ALL'; // ALL | VES | USD | USDT

  @override
  void initState() {
    super.initState();
    if (widget.initialCurrencyFilter != null) {
      _filter = widget.initialCurrencyFilter!.toUpperCase();
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<FinanceProvider>();
    final allAccounts = provider.accountSummaries;
    final filteredAccounts = _filter == 'ALL'
        ? allAccounts
        : allAccounts
            .where((acc) => acc.currency.toUpperCase() == _filter)
            .toList();

    final filteredUsdTotal = filteredAccounts.fold<double>(
      0.0,
      (sum, item) => sum + item.usdEquivalent,
    );

    final String primaryAmountText;
    final String? secondaryEquivText;
    if (_filter == 'ALL') {
      final converted = CurrencyConverter.fromUsd(
        filteredUsdTotal,
        provider.displayCurrency,
        provider.fxRates,
      );
      primaryAmountText = KaudalFormatters.formatMoney(
        converted,
        provider.displayCurrency,
        hidden: provider.hideBalance,
      );
      secondaryEquivText = provider.displayCurrency == 'USD'
          ? '≈ ${KaudalFormatters.formatMoney(CurrencyConverter.fromUsd(filteredUsdTotal, 'VES', provider.fxRates), 'VES', hidden: provider.hideBalance)}'
          : '≈ ${KaudalFormatters.formatMoney(filteredUsdTotal, 'USD', hidden: provider.hideBalance)}';
    } else {
      final nativeTotal = filteredAccounts.fold<double>(
        0.0,
        (sum, item) => sum + item.nativeBalance,
      );
      primaryAmountText = KaudalFormatters.formatMoney(
        nativeTotal,
        _filter,
        hidden: provider.hideBalance,
      );
      secondaryEquivText = _filter == 'USD'
          ? null
          : '≈ ${KaudalFormatters.formatMoney(filteredUsdTotal, 'USD', hidden: provider.hideBalance)}';
    }

    final slices = filteredAccounts.map((acc) {
      final color = switch (acc.currency) {
        'VES' => KaudalColors.amber,
        'USDT' => KaudalColors.emerald,
        _ => KaudalColors.electricBlue,
      };
      return DonutSlice(value: acc.usdEquivalent.abs(), color: color);
    }).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Cuentas y Balances')),
      floatingActionButton: FloatingActionButton(
        onPressed: () => showTransactionFormSheet(
          context,
          initialCurrency: _filter == 'ALL' ? provider.displayCurrency : _filter,
        ),
        backgroundColor: KaudalColors.electricBlue,
        foregroundColor: KaudalColors.white,
        child: const Icon(Icons.add_rounded, size: 28),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 96),
        children: [
          // Segmentador Todas | Bolívares | Dólares | USDT
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: KaudalColors.surfaceMuted,
              borderRadius: BorderRadius.circular(26),
              border: Border.all(color: KaudalColors.border),
            ),
            child: Row(
              children: [
                _FilterPill(
                  label: 'Todas',
                  selected: _filter == 'ALL',
                  onTap: () => setState(() => _filter = 'ALL'),
                ),
                _FilterPill(
                  label: 'Bs',
                  selected: _filter == 'VES',
                  onTap: () => setState(() => _filter = 'VES'),
                ),
                _FilterPill(
                  label: 'USD',
                  selected: _filter == 'USD',
                  onTap: () => setState(() => _filter = 'USD'),
                ),
                _FilterPill(
                  label: 'USDT',
                  selected: _filter == 'USDT',
                  onTap: () => setState(() => _filter = 'USDT'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          // Tarjeta Hero con gráfico Donut + Balance total (fiel a Rial)
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: KaudalColors.white,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: KaudalColors.border),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    DonutBalanceChart(slices: slices, size: 112),
                    const SizedBox(width: 18),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Text(
                                'Balance total',
                                style: TextStyle(
                                  color: KaudalColors.textSecondary,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(width: 6),
                              InkWell(
                                onTap: provider.toggleHideBalance,
                                child: Icon(
                                  provider.hideBalance
                                      ? Icons.visibility_off_outlined
                                      : Icons.visibility_outlined,
                                  size: 17,
                                  color: KaudalColors.textMuted,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            primaryAmountText,
                            style: const TextStyle(
                              fontSize: 26,
                              fontWeight: FontWeight.w800,
                              color: KaudalColors.navy,
                              letterSpacing: -0.7,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                          if (secondaryEquivText != null) ...[
                            const SizedBox(height: 2),
                            Text(
                              secondaryEquivText,
                              style: const TextStyle(
                                fontSize: 13,
                                color: KaudalColors.textMuted,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                CurrencyPillSelector(
                  selectedCurrency: provider.displayCurrency,
                  onSelected: provider.setDisplayCurrency,
                  darkSurface: false,
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          Row(
            children: [
              Text(
                '${filteredAccounts.length} ${filteredAccounts.length == 1 ? 'cuenta' : 'cuentas'}',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: KaudalColors.textMuted,
                ),
              ),
              const Spacer(),
              Text(
                KaudalFormatters.formatRate(provider.fxRates.usdToVes, 'USD'),
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: KaudalColors.electricBlue,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          Container(
            decoration: BoxDecoration(
              color: KaudalColors.white,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: KaudalColors.border),
            ),
            child: Column(
              children: [
                for (int i = 0; i < filteredAccounts.length; i++) ...[
                  if (i > 0) const Divider(indent: 72),
                  _AccountRow(
                    summary: filteredAccounts[i],
                    hideBalance: provider.hideBalance,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  const _FilterPill({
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
        borderRadius: BorderRadius.circular(22),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: selected ? KaudalColors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(22),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: KaudalColors.navy.withValues(alpha: 0.06),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: selected ? KaudalColors.navy : KaudalColors.textMuted,
            ),
          ),
        ),
      ),
    );
  }
}

class _AccountRow extends StatelessWidget {
  const _AccountRow({
    required this.summary,
    required this.hideBalance,
  });

  final AccountBalanceSummary summary;
  final bool hideBalance;

  @override
  Widget build(BuildContext context) {
    final (Color color, IconData icon) = switch (summary.currency) {
      'VES' => (KaudalColors.amber, Icons.payments_rounded),
      'USDT' => (KaudalColors.emerald, Icons.currency_bitcoin_rounded),
      _ => (KaudalColors.electricBlue, Icons.account_balance_wallet_rounded),
    };

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${summary.accountName} (${summary.currency.toLowerCase()})',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: KaudalColors.navy,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  summary.currency == 'USD'
                      ? KaudalFormatters.formatMoney(
                          summary.nativeBalance,
                          'USD',
                          hidden: hideBalance,
                        )
                      : '${KaudalFormatters.formatMoney(summary.nativeBalance, summary.currency, hidden: hideBalance)}  ≈  ${KaudalFormatters.formatMoney(summary.usdEquivalent, 'USD', hidden: hideBalance)}',
                  style: const TextStyle(
                    fontSize: 13,
                    color: KaudalColors.textSecondary,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: KaudalColors.surfaceMuted,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              summary.currency,
              style: TextStyle(
                color: color,
                fontSize: 11,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
