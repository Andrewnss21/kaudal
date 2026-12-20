import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/categories.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/kaudal_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../domain/entities/finance_transaction.dart';
import '../../providers/finance_provider.dart';
import '../../widgets/empty_state_card.dart';
import '../../widgets/magpie_weekly_bar_chart.dart';
import '../../widgets/magpie_widgets.dart';
import '../menu/backup_export_screen.dart';
import 'transaction_form_sheet.dart';

enum _ActivityFilterMode { all, income, expense }

/// Pantalla de Actividad / Movimientos inspirada en Magpie:
/// - Toggle segmentado (`Ingresos` / `Egresos` / `Todos`).
/// - Cifra tabular prominente y gráfico semanal de barras cápsula.
/// - Búsqueda, filtros en bottom sheet con manija y historial editable sin fricción.
class TransactionsScreen extends StatefulWidget {
  const TransactionsScreen({
    super.key,
    this.initialTypeFilter,
    this.embeddedInShell = false,
  });

  final TransactionType? initialTypeFilter;
  final bool embeddedInShell;

  @override
  State<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends State<TransactionsScreen> {
  final _searchController = TextEditingController();
  DateTime _selectedMonth = DateTime(DateTime.now().year, DateTime.now().month);
  late _ActivityFilterMode _mode;
  String? _currencyFilter;
  bool _onlyAntFilter = false;

  @override
  void initState() {
    super.initState();
    _mode = switch (widget.initialTypeFilter) {
      TransactionType.income => _ActivityFilterMode.income,
      TransactionType.expense => _ActivityFilterMode.expense,
      null => _ActivityFilterMode.all,
    };
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _changeMonth(int delta) {
    setState(() {
      _selectedMonth =
          DateTime(_selectedMonth.year, _selectedMonth.month + delta);
    });
  }

  void _openFilterSheet() {
    showModalBottomSheet<void>(
      context: context,
      barrierColor: AppTheme.sheetBarrierColor,
      backgroundColor: context.kdCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const MagpieSheetHandle(),
                  Text(
                    'Filtrar movimientos',
                    style: Theme.of(ctx).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Moneda',
                    style: Theme.of(ctx).textTheme.labelLarge,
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
                  const SizedBox(height: 10),
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    value: _onlyAntFilter,
                    activeTrackColor: KaudalColors.electricBlue,
                    title: const Text('Solo gastos hormiga'),
                    onChanged: (val) {
                      setModalState(() => _onlyAntFilter = val);
                      setState(() {});
                    },
                  ),
                  const SizedBox(height: 12),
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

    final monthBase = provider.transactions.where((tx) {
      return tx.occurredAt.year == _selectedMonth.year &&
          tx.occurredAt.month == _selectedMonth.month;
    }).toList();

    final filtered = monthBase.where((tx) {
      if (_mode == _ActivityFilterMode.income && !tx.isIncome) return false;
      if (_mode == _ActivityFilterMode.expense && !tx.isExpense) return false;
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
    final heroAmount = switch (_mode) {
      _ActivityFilterMode.income => incomeDisplay,
      _ActivityFilterMode.expense => expenseDisplay,
      _ActivityFilterMode.all => incomeDisplay - expenseDisplay,
    };
    final heroCaption = switch (_mode) {
      _ActivityFilterMode.income => 'Ingresos de ${KaudalFormatters.formatMonthYear(_selectedMonth)}',
      _ActivityFilterMode.expense => 'Egresos de ${KaudalFormatters.formatMonthYear(_selectedMonth)}',
      _ActivityFilterMode.all => 'Balance neto de ${KaudalFormatters.formatMonthYear(_selectedMonth)}',
    };

    // Serie semanal Lun–Dom para el gráfico estilo Magpie
    const dayLabels = ['Lun', 'Mar', 'Mié', 'Jue', 'Vie', 'Sáb', 'Dom'];
    final dayBuckets = List<double>.filled(7, 0.0);
    for (final tx in filtered) {
      final weekdayIdx = (tx.occurredAt.weekday - 1).clamp(0, 6);
      dayBuckets[weekdayIdx] += provider.convertUsdToDisplay(tx.amountUsd);
    }
    final peakValue = dayBuckets.reduce(math.max);
    final barPoints = List<WeeklyBarPoint>.generate(
      7,
      (i) => WeeklyBarPoint(label: dayLabels[i], value: dayBuckets[i]),
    );
    final chartAccent = switch (_mode) {
      _ActivityFilterMode.income => KaudalColors.emerald,
      _ActivityFilterMode.expense =>
        context.isDarkMode ? KaudalColors.electricBlue : KaudalColors.navy,
      _ActivityFilterMode.all => KaudalColors.electricBlue,
    };

    final hasExtraFilters = _currencyFilter != null || _onlyAntFilter;

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: !widget.embeddedInShell,
        title: const Text('Actividad'),
        actions: [
          IconButton(
            tooltip: 'Registrar movimiento',
            onPressed: () => showTransactionFormSheet(
              context,
              initialType: _mode == _ActivityFilterMode.income
                  ? TransactionType.income
                  : TransactionType.expense,
            ),
            icon: const Icon(Icons.add_circle_outline_rounded),
          ),
          IconButton(
            tooltip: 'Exportar respaldo',
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const BackupExportScreen(),
              ),
            ),
            icon: const Icon(Icons.download_outlined),
          ),
        ],
      ),
      body: ListView(
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        padding: EdgeInsets.fromLTRB(
          18,
          6,
          18,
          widget.embeddedInShell ? 124 : 36,
        ),
        children: [
          // Toggle segmentado estilo Magpie (Todos / Ingresos / Egresos)
          Center(
            child: MagpieSegmentedToggle<_ActivityFilterMode>(
              selected: _mode,
              onChanged: (next) => setState(() => _mode = next),
              options: const [
                (value: _ActivityFilterMode.all, label: 'Todos'),
                (value: _ActivityFilterMode.income, label: 'Ingresos'),
                (value: _ActivityFilterMode.expense, label: 'Egresos'),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Balance/flujo principal tabular centrado
          Text(
            heroCaption,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w500,
              color: context.kdTextSecondary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            KaudalFormatters.formatMoney(
              heroAmount,
              provider.displayCurrency,
              hidden: provider.hideBalance,
            ),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 34,
              fontWeight: FontWeight.w800,
              color: context.kdTextPrimary,
              letterSpacing: -1.1,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 16),

          // Tarjeta con gráfico semanal de barras cápsula estilo Magpie
          Container(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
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
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _mode == _ActivityFilterMode.income
                              ? 'Ingresos por día'
                              : 'Flujo semanal',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: context.kdTextSecondary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          KaudalFormatters.formatMoney(
                            _mode == _ActivityFilterMode.income
                                ? incomeDisplay
                                : expenseDisplay,
                            provider.displayCurrency,
                            hidden: provider.hideBalance,
                          ),
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: context.kdTextPrimary,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                    const Spacer(),
                    InkWell(
                      onTap: () => showTransactionFormSheet(context),
                      borderRadius: BorderRadius.circular(20),
                      child: Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: context.isDarkMode
                              ? KaudalColors.electricBlue
                              : KaudalColors.navy,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.north_east_rounded,
                          color: KaudalColors.white,
                          size: 16,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                MagpieWeeklyBarChart(
                  points: barPoints,
                  accentColor: chartAccent,
                  peakBadgeText: peakValue > 0 && !provider.hideBalance
                      ? KaudalFormatters.formatMoney(
                          peakValue,
                          provider.displayCurrency,
                        )
                      : '',
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Selector mensual pill (< Diciembre 2026 >)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
            decoration: BoxDecoration(
              color: context.kdCard,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: context.kdBorder),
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
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: context.kdTextPrimary,
                  ),
                ),
                IconButton(
                  onPressed: () => _changeMonth(1),
                  icon: const Icon(Icons.chevron_right_rounded),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Búsqueda + Filtro
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _searchController,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: 'Buscar movimiento, cuenta o nota...',
                    prefixIcon: const Icon(Icons.search_rounded, size: 20),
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
                    color: hasExtraFilters
                        ? KaudalColors.electricBlue
                        : context.kdCard,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: hasExtraFilters
                          ? KaudalColors.electricBlue
                          : context.kdBorder,
                    ),
                  ),
                  child: Icon(
                    Icons.tune_rounded,
                    size: 20,
                    color: hasExtraFilters
                        ? KaudalColors.white
                        : context.kdTextPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          Row(
            children: [
              Text(
                'Historial',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: context.kdSurfaceMuted,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${filtered.length}',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: context.kdTextSecondary,
                  ),
                ),
              ),
              const Spacer(),
              if (hasExtraFilters)
                TextButton(
                  onPressed: () {
                    setState(() {
                      _currencyFilter = null;
                      _onlyAntFilter = false;
                    });
                  },
                  child: const Text('Limpiar'),
                ),
            ],
          ),
          const SizedBox(height: 8),

          if (filtered.isEmpty)
            EmptyStateCard(
              icon: Icons.swap_vert_rounded,
              title: 'Sin movimientos',
              subtitle:
                  'Registra tus ingresos y egresos con el teclado integrado y conserva su tasa histórica.',
              actionLabel: 'Registrar movimiento',
              onAction: () => showTransactionFormSheet(context),
            )
          else
            ..._buildGroupedList(context, filtered, provider),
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
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: context.kdTextMuted,
            ),
          ),
        ),
      );
      widgets.add(
        Container(
          margin: const EdgeInsets.only(bottom: 10),
          decoration: BoxDecoration(
            color: context.kdCard,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: context.kdBorder),
          ),
          child: Column(
            children: [
              for (int i = 0; i < list.length; i++) ...[
                if (i > 0) const Divider(indent: 68, endIndent: 16),
                _TransactionRow(
                  transaction: list[i],
                  hideBalance: provider.hideBalance,
                  onTap: () =>
                      showTransactionFormSheet(context, existing: list[i]),
                ),
              ],
            ],
          ),
        ),
      );
    });
    return widgets;
  }
}

class _TransactionRow extends StatelessWidget {
  const _TransactionRow({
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
        transaction.isIncome ? KaudalColors.emerald : context.kdTextPrimary;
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
      borderRadius: BorderRadius.circular(20),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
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
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          transaction.note.isNotEmpty
                              ? transaction.note
                              : transaction.category,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                            color: context.kdTextPrimary,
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
                            color: context.kdAmberSoft,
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
                  const SizedBox(height: 2),
                  Text(
                    '${transaction.category} · ${transaction.accountName}',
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
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                    color: amountColor,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  secondaryEquiv,
                  style: TextStyle(
                    fontSize: 11,
                    color: context.kdTextMuted,
                    fontFeatures: const [FontFeature.tabularFigures()],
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
