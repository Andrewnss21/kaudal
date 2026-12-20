import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/categories.dart';
import '../../../core/services/currency_converter.dart';
import '../../../core/theme/kaudal_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/validators.dart';
import '../../../domain/entities/finance_transaction.dart';
import '../../providers/finance_provider.dart';
import '../../widgets/kaudal_logo.dart';
import '../transactions/transaction_form_sheet.dart';

/// Calculadora multimoneda estilo Rial (USD / VES / USDT) con teclado numérico propio
/// y actualización directa de tasas de cambio persistidas en SQLite (`fx_rates`).
class FxCalculatorScreen extends StatefulWidget {
  const FxCalculatorScreen({super.key});

  @override
  State<FxCalculatorScreen> createState() => _FxCalculatorScreenState();
}

class _FxCalculatorScreenState extends State<FxCalculatorScreen> {
  String _fromCurrency = 'USD';
  String _toCurrency = 'VES';
  String _expression = '1';

  double get _evaluatedInput {
    final clean = _expression.replaceAll(',', '.').trim();
    if (clean.isEmpty) return 0.0;
    return _evaluateBasicExpression(clean) ?? 0.0;
  }

  void _appendToken(String token) {
    setState(() {
      if (token == 'C') {
        _expression = '0';
        return;
      }
      if (token == '⌫') {
        if (_expression.length <= 1) {
          _expression = '0';
        } else {
          _expression = _expression.substring(0, _expression.length - 1);
        }
        return;
      }
      if (token == '=') {
        final result = _evaluatedInput;
        _expression = result == result.roundToDouble()
            ? result.toStringAsFixed(0)
            : result.toStringAsFixed(2);
        return;
      }

      const ops = {'+', '-', '×', '÷'};
      if (ops.contains(token)) {
        if (_expression.isEmpty) return;
        final last = _expression[_expression.length - 1];
        if (ops.contains(last)) {
          _expression = _expression.substring(0, _expression.length - 1) + token;
        } else {
          _expression += token;
        }
        return;
      }

      if (token == ',') {
        final parts = _expression.split(RegExp(r'[+\-×÷]'));
        if (parts.last.contains(',') || parts.last.contains('.')) return;
        _expression += ',';
        return;
      }

      if (_expression == '0' && token != ',') {
        _expression = token == '00' ? '0' : token;
      } else if (_expression.length < 18) {
        _expression += token;
      }
    });
  }

  void _swapCurrencies() {
    setState(() {
      final tmp = _fromCurrency;
      _fromCurrency = _toCurrency;
      _toCurrency = tmp;
    });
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
    final provider = context.watch<FinanceProvider>();
    final rates = provider.fxRates;
    final inputVal = _evaluatedInput;
    final converted = CurrencyConverter.convert(
      amount: inputVal,
      fromCurrency: _fromCurrency,
      toCurrency: _toCurrency,
      rates: rates,
    );
    final unitRate = CurrencyConverter.directRate(
      fromCurrency: _fromCurrency,
      toCurrency: _toCurrency,
      rates: rates,
    );

    final rateDescription =
        '1 $_fromCurrency = ${KaudalFormatters.formatMoney(unitRate, _toCurrency)}';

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
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Moneda origen
                  Align(
                    alignment: Alignment.centerLeft,
                    child: _CurrencyDropdownPill(
                      value: _fromCurrency,
                      onChanged: (val) {
                        if (val == null) return;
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
                  Text(
                    '${KaudalFormatters.currencySymbol(_fromCurrency)} $_expression',
                    style: const TextStyle(
                      fontSize: 38,
                      fontWeight: FontWeight.w800,
                      color: KaudalColors.navy,
                      letterSpacing: -1.1,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Línea divisora con botón circular de intercambio (estilo Rial)
                  Stack(
                    alignment: Alignment.center,
                    children: [
                      const Divider(color: KaudalColors.border, thickness: 1),
                      InkWell(
                        onTap: _swapCurrencies,
                        borderRadius: BorderRadius.circular(28),
                        child: Container(
                          width: 48,
                          height: 48,
                          decoration: const BoxDecoration(
                            color: KaudalColors.electricBlue,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.swap_vert_rounded,
                            color: KaudalColors.white,
                            size: 24,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // Moneda destino
                  Align(
                    alignment: Alignment.centerLeft,
                    child: _CurrencyDropdownPill(
                      value: _toCurrency,
                      onChanged: (val) {
                        if (val == null) return;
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
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Text(
                          KaudalFormatters.formatMoney(converted, _toCurrency),
                          style: const TextStyle(
                            fontSize: 36,
                            fontWeight: FontWeight.w800,
                            color: KaudalColors.electricBlue,
                            letterSpacing: -1.0,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                      IconButton.filledTonal(
                        tooltip: 'Copiar resultado',
                        onPressed: () async {
                          final formatted = KaudalFormatters.formatMoney(
                            converted,
                            _toCurrency,
                          );
                          await Clipboard.setData(ClipboardData(text: formatted));
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Copiado: $formatted')),
                            );
                          }
                        },
                        icon: const Icon(Icons.copy_rounded, size: 18),
                      ),
                      const SizedBox(width: 6),
                      IconButton.filledTonal(
                        tooltip: 'Registrar como movimiento',
                        onPressed: () {
                          showTransactionFormSheet(
                            context,
                            initialType: TransactionType.expense,
                            initialAmount: converted > 0 ? converted : inputVal,
                            initialCurrency:
                                converted > 0 ? _toCurrency : _fromCurrency,
                          );
                        },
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
                        color: KaudalColors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: KaudalColors.border),
                      ),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                rateDescription,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14,
                                  color: KaudalColors.navy,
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
                            style: const TextStyle(
                              fontSize: 11,
                              color: KaudalColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Center(
                    child: KaudalLogo(size: 18, darkSurface: false),
                  ),
                ],
              ),
            ),
          ),

          // Teclado numérico estilo Rial
          Container(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 18),
            decoration: const BoxDecoration(
              color: KaudalColors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
              border: Border(top: BorderSide(color: KaudalColors.border)),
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
                        showTransactionFormSheet(
                          context,
                          initialAmount: inputVal > 0 ? inputVal : 1.0,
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
        ],
      ),
    );
  }

  /// Evaluador aritmético seguro de 4 operaciones con precedencia (`×`/`÷` antes de `+`/`-`).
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

    // Primera pasada: multiplicación y división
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

    // Segunda pasada: suma y resta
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
        color: KaudalColors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: KaudalColors.border),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          borderRadius: BorderRadius.circular(16),
          icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 20),
          items: KaudalCategories.supportedCurrencies
              .map(
                (code) => DropdownMenuItem(
                  value: code,
                  child: Text(
                    '$code · ${KaudalFormatters.currencyLabel(code)}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                      color: KaudalColors.navy,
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
            child: InkWell(
              onTap: () => onTap(keys[i]),
              borderRadius: BorderRadius.circular(22),
              child: Container(
                height: 50,
                decoration: BoxDecoration(
                  color: primaryIndex == i
                      ? KaudalColors.electricBlue
                      : (navyIndex == i
                          ? KaudalColors.navy
                          : (accentIndices.contains(i)
                              ? KaudalColors.electricBlueSoft
                              : KaudalColors.surfaceMuted)),
                  borderRadius: BorderRadius.circular(22),
                ),
                alignment: Alignment.center,
                child: Text(
                  keys[i],
                  style: TextStyle(
                    fontSize: keys[i].length > 2 ? 12 : 19,
                    fontWeight: FontWeight.w700,
                    color: (primaryIndex == i || navyIndex == i)
                        ? KaudalColors.white
                        : (warningIndex == i
                            ? KaudalColors.rose
                            : (accentIndices.contains(i)
                                ? KaudalColors.electricBlue
                                : KaudalColors.navy)),
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
