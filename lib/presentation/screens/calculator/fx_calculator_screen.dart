import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/categories.dart';
import '../../../core/services/currency_converter.dart';
import '../../../core/theme/kaudal_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/validators.dart';
import '../../../domain/entities/finance_transaction.dart';
import '../../../domain/entities/fx_rate.dart';
import '../../providers/finance_provider.dart';
import '../../widgets/kaudal_logo.dart';
import '../../widgets/tactile_keypad_button.dart';
import '../transactions/transaction_form_sheet.dart';

/// Calculadora multimoneda (USD / VES / USDT) de cero lag:
/// - Visor origen y visor convertido aislados en sus propios [RepaintBoundary] +
///   [ValueListenableBuilder] sobre `_expressionNotifier`.
/// - Cero `setState` de pantalla completa y cero `notifyListeners()` al teclear.
/// - Teclado estático en [RepaintBoundary] con botones ligeros y háptica no bloqueante.
class FxCalculatorScreen extends StatefulWidget {
  const FxCalculatorScreen({super.key});

  @override
  State<FxCalculatorScreen> createState() => _FxCalculatorScreenState();
}

class _FxCalculatorScreenState extends State<FxCalculatorScreen> {
  final ValueNotifier<String> _expressionNotifier = ValueNotifier<String>('1');
  String _fromCurrency = 'USD';
  String _toCurrency = 'VES';

  @override
  void dispose() {
    _expressionNotifier.dispose();
    super.dispose();
  }

  double _evaluateExpression(String raw) {
    final clean = raw.replaceAll(',', '.').trim();
    if (clean.isEmpty) return 0.0;
    return _evaluateBasicExpression(clean) ?? 0.0;
  }

  void _appendToken(String token) {
    final expr = _expressionNotifier.value;

    if (token == 'C') {
      if (expr != '0') _expressionNotifier.value = '0';
      return;
    }
    if (token == '⌫') {
      final next = expr.length <= 1 ? '0' : expr.substring(0, expr.length - 1);
      if (next != expr) _expressionNotifier.value = next;
      return;
    }
    if (token == '=') {
      final result = _evaluateExpression(expr);
      _expressionNotifier.value = result == result.roundToDouble()
          ? result.toStringAsFixed(0)
          : result.toStringAsFixed(2);
      return;
    }

    const ops = {'+', '-', '×', '÷'};
    if (ops.contains(token)) {
      if (expr.isEmpty) return;
      final last = expr[expr.length - 1];
      if (ops.contains(last)) {
        _expressionNotifier.value = expr.substring(0, expr.length - 1) + token;
      } else {
        _expressionNotifier.value = expr + token;
      }
      return;
    }

    if (token == ',') {
      final parts = expr.split(RegExp(r'[+\-×÷]'));
      if (parts.last.contains(',') || parts.last.contains('.')) return;
      _expressionNotifier.value = '$expr,';
      return;
    }

    if (expr == '0' && token != ',') {
      final next = token == '00' ? '0' : token;
      if (next != expr) _expressionNotifier.value = next;
    } else if (expr.length < 18) {
      _expressionNotifier.value = expr + token;
    }
  }

  void _swapCurrencies() {
    unawaited(HapticFeedback.selectionClick());
    setState(() {
      final tmp = _fromCurrency;
      _fromCurrency = _toCurrency;
      _toCurrency = tmp;
    });
  }

  Future<void> _copyConverted(FxRateSnapshot rates) async {
    unawaited(HapticFeedback.selectionClick());
    final inputVal = _evaluateExpression(_expressionNotifier.value);
    final converted = CurrencyConverter.convert(
      amount: inputVal,
      fromCurrency: _fromCurrency,
      toCurrency: _toCurrency,
      rates: rates,
    );
    final formatted = KaudalFormatters.formatMoney(converted, _toCurrency);
    await Clipboard.setData(ClipboardData(text: formatted));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Copiado: $formatted')),
      );
    }
  }

  void _registerConverted(FxRateSnapshot rates) {
    unawaited(HapticFeedback.lightImpact());
    final inputVal = _evaluateExpression(_expressionNotifier.value);
    final converted = CurrencyConverter.convert(
      amount: inputVal,
      fromCurrency: _fromCurrency,
      toCurrency: _toCurrency,
      rates: rates,
    );
    showTransactionFormSheet(
      context,
      initialType: TransactionType.expense,
      initialAmount: converted > 0 ? converted : inputVal,
      initialCurrency: converted > 0 ? _toCurrency : _fromCurrency,
    );
  }

  Future<void> _showEditRatesDialog() async {
    final provider = context.read<FinanceProvider>();
    final usdCtrl = TextEditingController(
      text: provider.fxRates.usdToVes.toStringAsFixed(2),
    );
    final usdtCtrl = TextEditingController(
      text: provider.fxRates.usdtToVes.toStringAsFixed(2),
    );
    final formKey = GlobalKey<FormState>();

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Actualizar tasas de cambio'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: usdCtrl,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                validator: (v) =>
                    KaudalValidators.positiveAmount(v, label: 'Tasa USD'),
                decoration: const InputDecoration(
                  labelText: '1 USD en Bolívares (Bs)',
                  hintText: 'Ej. 947.40',
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: usdtCtrl,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                validator: (v) =>
                    KaudalValidators.positiveAmount(v, label: 'Tasa USDT'),
                decoration: const InputDecoration(
                  labelText: '1 USDT en Bolívares (Bs)',
                  hintText: 'Ej. 965.00',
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
            child: const Text('Guardar tasas'),
          ),
        ],
      ),
    );

    if (saved == true && mounted) {
      final usdVal = KaudalValidators.parseAmount(usdCtrl.text);
      final usdtVal = KaudalValidators.parseAmount(usdtCtrl.text);
      if (usdVal != null && usdVal > 0) {
        await provider.saveFxRate(
          baseCurrency: 'USD',
          vesPerUnit: usdVal,
          sourceLabel: 'Tasa manual',
        );
      }
      if (usdtVal != null && usdtVal > 0) {
        await provider.saveFxRate(
          baseCurrency: 'USDT',
          vesPerUnit: usdtVal,
          sourceLabel: 'Tasa manual',
        );
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Tasas guardadas en SQLite correctamente.'),
          ),
        );
      }
    }
    usdCtrl.dispose();
    usdtCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final rates = context.select<FinanceProvider, FxRateSnapshot>(
      (p) => p.fxRates,
    );
    final unitRate = CurrencyConverter.directRate(
      fromCurrency: _fromCurrency,
      toCurrency: _toCurrency,
      rates: rates,
    );
    final rateDescription =
        '1 $_fromCurrency = ${KaudalFormatters.formatMoney(unitRate, _toCurrency)}';
    final fromSymbol = KaudalFormatters.currencySymbol(_fromCurrency);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Calculadora FX'),
        actions: [
          IconButton(
            tooltip: 'Editar tasas de cambio',
            onPressed: _showEditRatesDialog,
            icon: const Icon(Icons.tune_rounded),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(
                parent: AlwaysScrollableScrollPhysics(),
              ),
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: _CurrencyDropdownPill(
                      value: _fromCurrency,
                      onChanged: (val) {
                        if (val == null) return;
                        unawaited(HapticFeedback.selectionClick());
                        setState(() {
                          if (val == _toCurrency) {
                            _toCurrency = _fromCurrency;
                          }
                          _fromCurrency = val;
                        });
                      },
                    ),
                  ),
                  const SizedBox(height: 10),

                  // Visor numérico origen aislado en su propio RepaintBoundary
                  RepaintBoundary(
                    child: ValueListenableBuilder<String>(
                      valueListenable: _expressionNotifier,
                      builder: (context, expr, _) {
                        final fontSize = expr.length > 13
                            ? 26.0
                            : (expr.length > 9 ? 32.0 : 38.0);
                        return Text(
                          '$fromSymbol $expr',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: fontSize,
                            fontWeight: FontWeight.w800,
                            color: context.kdTextPrimary,
                            letterSpacing: -1.1,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Separador + botón swap (fuera de ValueListenableBuilder: nunca se reconstruye al teclear)
                  Stack(
                    alignment: Alignment.center,
                    children: [
                      Divider(color: context.kdBorder, thickness: 1),
                      TactileKeypadButton(
                        height: 48,
                        borderRadius: 24,
                        backgroundColor: KaudalColors.electricBlue,
                        onPressed: _swapCurrencies,
                        child: const SizedBox(
                          width: 48,
                          child: Icon(
                            Icons.swap_vert_rounded,
                            color: KaudalColors.white,
                            size: 24,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // Selector moneda destino (fuera de ValueListenableBuilder)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: _CurrencyDropdownPill(
                      value: _toCurrency,
                      onChanged: (val) {
                        if (val == null) return;
                        unawaited(HapticFeedback.selectionClick());
                        setState(() {
                          if (val == _fromCurrency) {
                            _fromCurrency = _toCurrency;
                          }
                          _toCurrency = val;
                        });
                      },
                    ),
                  ),
                  const SizedBox(height: 10),

                  // Visor convertido aislado en RepaintBoundary + botones estáticos al lado
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: RepaintBoundary(
                          child: ValueListenableBuilder<String>(
                            valueListenable: _expressionNotifier,
                            builder: (context, expr, _) {
                              final inputVal = _evaluateExpression(expr);
                              final converted = CurrencyConverter.convert(
                                amount: inputVal,
                                fromCurrency: _fromCurrency,
                                toCurrency: _toCurrency,
                                rates: rates,
                              );
                              final formatted = KaudalFormatters.formatMoney(
                                converted,
                                _toCurrency,
                              );
                              final fontSize = formatted.length > 15
                                  ? 24.0
                                  : (formatted.length > 11 ? 29.0 : 34.0);
                              return Text(
                                formatted,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: fontSize,
                                  fontWeight: FontWeight.w800,
                                  color: KaudalColors.electricBlue,
                                  letterSpacing: -1.0,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                      IconButton.filledTonal(
                        tooltip: 'Copiar resultado',
                        onPressed: () => _copyConverted(rates),
                        icon: const Icon(Icons.copy_rounded, size: 18),
                      ),
                      const SizedBox(width: 6),
                      IconButton.filledTonal(
                        tooltip: 'Registrar como movimiento',
                        onPressed: () => _registerConverted(rates),
                        icon: const Icon(Icons.add_card_rounded, size: 18),
                      ),
                    ],
                  ),

                  const SizedBox(height: 16),

                  // Banner de tasa actual editable
                  InkWell(
                    onTap: _showEditRatesDialog,
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: context.kdCard,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: context.kdBorder),
                      ),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                rateDescription,
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14,
                                  color: context.kdTextPrimary,
                                ),
                              ),
                              const SizedBox(width: 6),
                              const Icon(
                                Icons.edit_rounded,
                                size: 14,
                                color: KaudalColors.electricBlue,
                              ),
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text(
                            rates.updatedAt != null
                                ? 'Actualizado ${KaudalFormatters.formatTimestamp(rates.updatedAt!)} · Toca para editar'
                                : 'Tasa de referencia local · Toca para editar',
                            style: TextStyle(
                              fontSize: 11,
                              color: context.kdTextMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Center(child: KaudalLogo(size: 20)),
                ],
              ),
            ),
          ),

          // Grid de teclas aislado en RepaintBoundary con filas estáticas
          RepaintBoundary(
            child: Container(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 18),
              decoration: BoxDecoration(
                color: context.kdCard,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(26)),
                border: Border(top: BorderSide(color: context.kdBorder)),
              ),
              child: SafeArea(
                top: false,
                child: Column(
                  children: [
                    _KeypadRow(
                      keys: const ['÷', '×', '-', '+'],
                      onTap: _appendToken,
                      accentIndices: const {0, 1, 2, 3},
                    ),
                    const SizedBox(height: 8),
                    _KeypadRow(
                      keys: const ['1', '2', '3', '⌫'],
                      onTap: _appendToken,
                    ),
                    const SizedBox(height: 8),
                    _KeypadRow(
                      keys: const ['4', '5', '6', 'C'],
                      onTap: _appendToken,
                      warningIndex: 3,
                    ),
                    const SizedBox(height: 8),
                    _KeypadRow(
                      keys: const ['7', '8', '9', '='],
                      onTap: _appendToken,
                      primaryIndex: 3,
                    ),
                    const SizedBox(height: 8),
                    _KeypadRow(
                      keys: const [',', '0', '00', 'USAR'],
                      onTap: (token) {
                        if (token == 'USAR') {
                          final val =
                              _evaluateExpression(_expressionNotifier.value);
                          showTransactionFormSheet(
                            context,
                            initialAmount: val > 0 ? val : 1.0,
                            initialCurrency: _fromCurrency,
                          );
                        } else {
                          _appendToken(token);
                        }
                      },
                      navyIndex: 3,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  static double? _evaluateBasicExpression(String expr) {
    final tokens = <String>[];
    final current = StringBuffer();
    for (int i = 0; i < expr.length; i++) {
      final ch = expr[i];
      if ('+-×÷'.contains(ch)) {
        if (current.isNotEmpty) {
          tokens.add(current.toString());
          current.clear();
        }
        tokens.add(ch);
      } else {
        current.write(ch);
      }
    }
    if (current.isNotEmpty) tokens.add(current.toString());
    if (tokens.isEmpty) return 0.0;
    if ('+-×÷'.contains(tokens.last)) tokens.removeLast();
    if (tokens.isEmpty) return 0.0;

    final values = <double>[];
    final ops = <String>[];
    for (int i = 0; i < tokens.length; i++) {
      final tok = tokens[i];
      if (i.isEven) {
        final numVal = double.tryParse(tok);
        if (numVal == null) return null;
        values.add(numVal);
      } else {
        ops.add(tok);
      }
    }
    if (values.isEmpty) return 0.0;

    final reducedValues = <double>[values.first];
    final reducedOps = <String>[];
    for (int i = 0; i < ops.length && i + 1 < values.length; i++) {
      final op = ops[i];
      final nextVal = values[i + 1];
      if (op == '×') {
        reducedValues[reducedValues.length - 1] *= nextVal;
      } else if (op == '÷') {
        if (nextVal == 0) return 0.0;
        reducedValues[reducedValues.length - 1] /= nextVal;
      } else {
        reducedOps.add(op);
        reducedValues.add(nextVal);
      }
    }

    var total = reducedValues.first;
    for (int i = 0; i < reducedOps.length && i + 1 < reducedValues.length; i++) {
      if (reducedOps[i] == '+') {
        total += reducedValues[i + 1];
      } else {
        total -= reducedValues[i + 1];
      }
    }
    return total < 0 ? 0.0 : total;
  }
}

class _CurrencyDropdownPill extends StatelessWidget {
  const _CurrencyDropdownPill({
    required this.value,
    required this.onChanged,
  });

  final String value;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
      decoration: BoxDecoration(
        color: context.kdCard,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: context.kdBorder),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          dropdownColor: context.kdCard,
          borderRadius: BorderRadius.circular(16),
          icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 20),
          items: KaudalCategories.supportedCurrencies
              .map(
                (code) => DropdownMenuItem(
                  value: code,
                  child: Text(
                    '$code · ${KaudalFormatters.currencyLabel(code)}',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                      color: context.kdTextPrimary,
                    ),
                  ),
                ),
              )
              .toList(),
          onChanged: onChanged,
        ),
      ),
    );
  }
}

class _KeypadRow extends StatelessWidget {
  const _KeypadRow({
    required this.keys,
    required this.onTap,
    this.accentIndices = const {},
    this.warningIndex,
    this.primaryIndex,
    this.navyIndex,
  });

  final List<String> keys;
  final ValueChanged<String> onTap;
  final Set<int> accentIndices;
  final int? warningIndex;
  final int? primaryIndex;
  final int? navyIndex;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (int i = 0; i < keys.length; i++) ...[
          if (i > 0) const SizedBox(width: 8),
          Expanded(
            child: TactileKeypadButton(
              height: 50,
              borderRadius: 22,
              heavyHaptic: primaryIndex == i || navyIndex == i,
              backgroundColor: primaryIndex == i
                  ? KaudalColors.electricBlue
                  : (navyIndex == i
                      ? (context.isDarkMode
                          ? KaudalColors.sky
                          : KaudalColors.navy)
                      : (accentIndices.contains(i)
                          ? context.kdPrimarySoft
                          : context.kdSurfaceMuted)),
              onPressed: () => onTap(keys[i]),
              child: Text(
                keys[i],
                style: TextStyle(
                  fontSize: keys[i].length > 2 ? 12 : 19,
                  fontWeight: FontWeight.w700,
                  color: primaryIndex == i
                      ? KaudalColors.white
                      : (navyIndex == i
                          ? (context.isDarkMode
                              ? KaudalColors.navy
                              : KaudalColors.white)
                          : (warningIndex == i
                              ? KaudalColors.rose
                              : (accentIndices.contains(i)
                                  ? (context.isDarkMode
                                      ? KaudalColors.sky
                                      : KaudalColors.electricBlue)
                                  : context.kdTextPrimary))),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
