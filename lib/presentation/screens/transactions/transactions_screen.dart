import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/categories.dart';
import '../../../core/theme/kaudal_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../domain/entities/finance_transaction.dart';
import '../../providers/finance_provider.dart';
import '../../widgets/empty_state_card.dart';
import '../calculator/fx_calculator_screen.dart';
import '../menu/backup_export_screen.dart';
import 'transaction_form_sheet.dart';

class TransactionsScreen extends StatefulWidget {
  const TransactionsScreen({
    super.key,
    this.initialTypeFilter,
  });

  final TransactionType? initialTypeFilter;

  @override
  State<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends State<TransactionsScreen> {
  final _searchController = TextEditingController();
  DateTime _selectedMonth = DateTime(DateTime.now().year, DateTime.now().month);
  TransactionType? _typeFilter;
  String? _currencyFilter;
  bool _onlyAntFilter = false;
  bool _groupByDay = true;

  @override
  void initState() {
    super.initState();
    _typeFilter = widget.initialTypeFilter;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _changeMonth(int delta) {
    setState(() {
      _selectedMonth = DateTime(_selectedMonth.year, _selectedMonth.month + delta);
    });
  }

  void _openFilterSheet() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: KaudalColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Filtrar movimientos',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Tipo',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: [
                      ChoiceChip(
                        label: const Text('Todos'),
                        selected: _typeFilter == null,
                        onSelected: (_) {
                          setModalState(() => _typeFilter = null);
                          setState(() {});
                        },
                      ),
                      ChoiceChip(
                        label: const Text('Ingresos'),
                        selected: _typeFilter == TransactionType.income,
                        onSelected: (_) {
                          setModalState(
                            () => _typeFilter = TransactionType.income,
                          );
                          setState(() {});
                        },
                      ),
                      ChoiceChip(
                        label: const Text('Egresos'),
                        selected: _typeFilter == TransactionType.expense,
                        onSelected: (_) {
                          setModalState(
                            () => _typeFilter = TransactionType.expense,
                          );
                          setState(() {});
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Moneda',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: [
                      ChoiceChip(
                        label: const Text('Todas'),
                        selected: _currencyFilter == null,
                        onSelected: (_) {
                          setModalState(() => _currencyFilter = null);
                          setState(() {});
                        },
                      ),
                      for (final code in KaudalCategories.supportedCurrencies)
                        ChoiceChip(
                          label: Text(code),
                          selected: _currencyFilter == code,
                          onSelected: (_) {
                            setModalState(() => _currencyFilter = code);
                            setState(() {});
                          },
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    value: _onlyAntFilter,
                    title: const Text('Solo gastos hormiga'),
                    onChanged: (val) {
                      setModalState(() => _onlyAntFilter = val);
                      setState(() {});
                    },
                  ),
                  const SizedBox(height: 10),
                  FilledButton(
                    onPressed: () => Navigator.of(ctx).pop(),
                    child: const Text('Aplicar filtros'),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<FinanceProvider>();
    final query = _searchController.text.trim().toLowerCase();

    final monthTransactions = provider.transactions.where((tx) {
      final sameMonth = tx.occurredAt.year == _selectedMonth.year &&
          tx.occurredAt.month == _selectedMonth.month;
      if (!sameMonth) return false;
      if (_typeFilter != null && tx.type != _typeFilter) return false;
      if (_currencyFilter != null &&
          tx.currency.toUpperCase() != _currencyFilter) {
        return false;
      }
      if (_onlyAntFilter && !tx.isAntExpense) return false;
      if (query.isNotEmpty) {
        final match = tx.category.toLowerCase().contains(query) ||
            tx.note.toLowerCase().contains(query) ||
            tx.accountName.toLowerCase().contains(query) ||
            tx.currency.toLowerCase().contains(query);
        if (!match) return false;
      }
      return true;
    }).toList();

    final incomeDisplay = provider.convertUsdToDisplay(
      provider.monthlyIncomeUsd(_selectedMonth),
    );
    final expenseDisplay = provider.convertUsdToDisplay(
      provider.monthlyExpenseUsd(_selectedMonth),
    );
    final hasActiveFilters =
        _typeFilter != null || _currencyFilter != null || _onlyAntFilter;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Movimientos'),
        actions: [
          IconButton(
            tooltip: 'Exportar respaldo',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const BackupExportScreen(),
                ),
              );
            },
            icon: const Icon(Icons.download_rounded),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 6, 18, 96),
        children: [
          // Búsqueda + Filtro (fiel a Rial)
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _searchController,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: 'Buscar movimiento...',
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: _searchController.text.isNotEmpty
                        ? IconButton(
                            onPressed: () {
                              _searchController.clear();
                              setState(() {});
                            },
                            icon: const Icon(Icons.close_rounded, size: 18),
                          )
                        : null,
                    contentPadding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              InkWell(
                onTap: _openFilterSheet,
                borderRadius: BorderRadius.circular(24),
                child: Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: hasActiveFilters
                        ? KaudalColors.electricBlue
                        : KaudalColors.white,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: hasActiveFilters
                          ? KaudalColors.electricBlue
                          : KaudalColors.border,
                    ),
                  ),
                  child: Icon(
                    Icons.filter_alt_outlined,
                    color: hasActiveFilters
                        ? KaudalColors.white
                        : KaudalColors.navy,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Accesos rápidos circulares (como Rial: + Movimiento, ⇄ Calculadora)
          Row(
            children: [
              _CircleQuickAction(
                icon: Icons.add_rounded,
                label: 'Movimiento',
                onTap: () => showTransactionFormSheet(context),
              ),
              const SizedBox(width: 18),
              _CircleQuickAction(
                icon: Icons.swap_horiz_rounded,
                label: 'Conversor FX',
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const FxCalculatorScreen(),
                    ),
                  );
                },
              ),
              if (hasActiveFilters) ...[
                const Spacer(),
                TextButton(
                  onPressed: () {
                    setState(() {
                      _typeFilter = null;
                      _currencyFilter = null;
                      _onlyAntFilter = false;
                    });
                  },
                  child: const Text('Limpiar filtros'),
                ),
              ],
            ],
          ),
          const SizedBox(height: 16),

          // Selector mensual pill (< Diciembre 2026 >)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            decoration: BoxDecoration(
              color: KaudalColors.white,
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: KaudalColors.border),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  onPressed: () => _changeMonth(-1),
                  icon: const Icon(Icons.chevron_left_rounded),
                ),
                Text(
                  KaudalFormatters.formatMonthYear(_selectedMonth),
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: KaudalColors.navy,
                  ),
                ),
                IconButton(
                  onPressed: () => _changeMonth(1),
                  icon: const Icon(Icons.chevron_right_rounded),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Tarjetas gemelas Ingresos / Egresos
          Row(
            children: [
              Expanded(
                child: _FlowSummaryCard(
                  label: 'Ingresos',
                  amountText: KaudalFormatters.formatMoney(
                    incomeDisplay,
                    provider.displayCurrency,
                    hidden: provider.hideBalance,
                  ),
                  icon: Icons.arrow_upward_rounded,
                  accent: KaudalColors.emerald,
                  selected: _typeFilter == TransactionType.income,
                  onTap: () {
                    setState(() {
                      _typeFilter = _typeFilter == TransactionType.income
                          ? null
                          : TransactionType.income;
                    });
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _FlowSummaryCard(
                  label: 'Egresos',
                  amountText: KaudalFormatters.formatMoney(
                    expenseDisplay,
                    provider.displayCurrency,
                    hidden: provider.hideBalance,
                  ),
                  icon: Icons.arrow_downward_rounded,
                  accent: KaudalColors.rose,
                  selected: _typeFilter == TransactionType.expense,
                  onTap: () {
                    setState(() {
                      _typeFilter = _typeFilter == TransactionType.expense
                          ? null
                          : TransactionType.expense;
                    });
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Encabezado Historial + toggle lista/fecha
          Row(
            children: [
              Text(
                'Historial',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: KaudalColors.surfaceMuted,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${monthTransactions.length}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: KaudalColors.textSecondary,
                  ),
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: KaudalColors.surfaceMuted,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  children: [
                    _MiniToggle(
                      icon: Icons.format_list_bulleted_rounded,
                      selected: !_groupByDay,
                      onTap: () => setState(() => _groupByDay = false),
                    ),
                    _MiniToggle(
                      icon: Icons.calendar_view_day_rounded,
                      selected: _groupByDay,
                      onTap: () => setState(() => _groupByDay = true),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          if (monthTransactions.isEmpty)
            EmptyStateCard(
              icon: Icons.swap_vert_rounded,
              title: 'Sin movimientos',
              subtitle:
                  'Aquí verás todos tus ingresos y egresos registrados con su tasa histórica.',
              actionLabel: 'Registrar movimiento',
              onAction: () => showTransactionFormSheet(context),
            )
          else if (_groupByDay)
            ..._buildGroupedList(context, monthTransactions, provider)
          else
            ...monthTransactions.map(
              (tx) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _TransactionTile(
                  transaction: tx,
                  hideBalance: provider.hideBalance,
                  onTap: () => showTransactionFormSheet(context, existing: tx),
                ),
              ),
            ),
        ],
      ),
    );
  }

  List<Widget> _buildGroupedList(
    BuildContext context,
    List<FinanceTransaction> items,
    FinanceProvider provider,
  ) {
    final grouped = <String, List<FinanceTransaction>>{};
    for (final tx in items) {
      final key = KaudalFormatters.formatShortDate(tx.occurredAt);
      grouped.putIfAbsent(key, () => []).add(tx);
    }

    final widgets = <Widget>[];
    grouped.forEach((dateLabel, list) {
      widgets.add(
        Padding(
          padding: const EdgeInsets.only(top: 6, bottom: 8, left: 4),
          child: Text(
            dateLabel,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: KaudalColors.textMuted,
              letterSpacing: 0.2,
            ),
          ),
        ),
      );
      for (final tx in list) {
        widgets.add(
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _TransactionTile(
              transaction: tx,
              hideBalance: provider.hideBalance,
              onTap: () => showTransactionFormSheet(context, existing: tx),
            ),
          ),
        );
      }
    });
    return widgets;
  }
}

class _TransactionTile extends StatelessWidget {
  const _TransactionTile({
    required this.transaction,
    required this.hideBalance,
    required this.onTap,
  });

  final FinanceTransaction transaction;
  final bool hideBalance;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cat = KaudalCategories.byName(
      transaction.category,
      isIncome: transaction.isIncome,
    );
    final amountColor =
        transaction.isIncome ? KaudalColors.emerald : KaudalColors.navy;
    final signedAmount =
        transaction.isIncome ? transaction.amount : -transaction.amount;

    final secondaryEquiv = transaction.currency.toUpperCase() == 'USD'
        ? KaudalFormatters.formatMoney(
            transaction.historicalAmountVes,
            'VES',
            hidden: hideBalance,
          )
        : '≈ ${KaudalFormatters.formatMoney(transaction.amountUsd, 'USD', hidden: hideBalance)}';

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: KaudalColors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: KaudalColors.border),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: cat.color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(cat.icon, color: cat.color, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          transaction.note.isNotEmpty
                              ? transaction.note
                              : transaction.category,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: KaudalColors.navy,
                          ),
                        ),
                      ),
                      if (transaction.isAntExpense) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: KaudalColors.amberSoft,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Text(
                            'Hormiga',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: KaudalColors.amber,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${transaction.category} · ${transaction.accountName}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      color: KaudalColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  KaudalFormatters.formatMoney(
                    signedAmount,
                    transaction.currency,
                    showSign: true,
                    hidden: hideBalance,
                  ),
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: amountColor,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  secondaryEquiv,
                  style: const TextStyle(
                    fontSize: 11,
                    color: KaudalColors.textMuted,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _FlowSummaryCard extends StatelessWidget {
  const _FlowSummaryCard({
    required this.label,
    required this.amountText,
    required this.icon,
    required this.accent,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final String amountText;
  final IconData icon;
  final Color accent;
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
          color: KaudalColors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected ? accent : KaudalColors.border,
            width: selected ? 1.6 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 26,
                  height: 26,
                  decoration: BoxDecoration(
                    color: accent,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, color: KaudalColors.white, size: 15),
                ),
                const SizedBox(width: 8),
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: KaudalColors.textSecondary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              amountText,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 18,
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

class _CircleQuickAction extends StatelessWidget {
  const _CircleQuickAction({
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
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: KaudalColors.white,
              shape: BoxShape.circle,
              border: Border.all(color: KaudalColors.border),
            ),
            child: Icon(icon, color: KaudalColors.navy, size: 22),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: KaudalColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniToggle extends StatelessWidget {
  const _MiniToggle({
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? KaudalColors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Icon(
          icon,
          size: 18,
          color: selected ? KaudalColors.navy : KaudalColors.textMuted,
        ),
      ),
    );
  }
}
