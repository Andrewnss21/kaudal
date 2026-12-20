import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/kaudal_colors.dart';
import '../../core/utils/formatters.dart';

/// Mazo interactivo multimoneda (USD / VES / USDT) con intercambio físico en pila:
/// - Al tocar cualquier tarjeta trasera o su chip sincronizado, esa tarjeta se anima
///   con profundidad (posición, escala, opacidad y sombra) y pasa a ser la frontal.
/// - Mantiene sincronización bidireccional con los chips `USD / VES / USDT`.
/// - Soporta también deslizar verticalmente sobre la tarjeta frontal para rotar el mazo.
class InteractiveCurrencyDeck extends StatefulWidget {
  const InteractiveCurrencyDeck({
    super.key,
    required this.activeCurrency,
    required this.totalDisplayBalance,
    required this.deltaDisplay,
    required this.usdBalance,
    required this.vesBalance,
    required this.usdtBalance,
    required this.usdToVesRate,
    required this.usdtToVesRate,
    required this.hideBalance,
    required this.userName,
    required this.onCurrencySelected,
    required this.onToggleHide,
    required this.onAddPressed,
    required this.onOpenAccounts,
  });

  final String activeCurrency;
  final double totalDisplayBalance;
  final double deltaDisplay;
  final double usdBalance;
  final double vesBalance;
  final double usdtBalance;
  final double usdToVesRate;
  final double usdtToVesRate;
  final bool hideBalance;
  final String userName;
  final ValueChanged<String> onCurrencySelected;
  final VoidCallback onToggleHide;
  final VoidCallback onAddPressed;
  final VoidCallback onOpenAccounts;

  @override
  State<InteractiveCurrencyDeck> createState() =>
      _InteractiveCurrencyDeckState();
}

class _InteractiveCurrencyDeckState extends State<InteractiveCurrencyDeck> {
  static const List<String> _allCurrencies = ['USD', 'VES', 'USDT'];

  /// Orden de pila: índice 0 = tarjeta frontal, índice 1 = media, índice 2 = fondo.
  late List<String> _deckOrder;

  @override
  void initState() {
    super.initState();
    _deckOrder = _buildInitialOrder(widget.activeCurrency);
  }

  @override
  void didUpdateWidget(covariant InteractiveCurrencyDeck oldWidget) {
    super.didUpdateWidget(oldWidget);
    final incoming = widget.activeCurrency.toUpperCase();
    if (_deckOrder.first != incoming && _allCurrencies.contains(incoming)) {
      _bringToFront(incoming, notifyParent: false);
    }
  }

  List<String> _buildInitialOrder(String active) {
    final code = active.toUpperCase();
    final rest = _allCurrencies.where((c) => c != code).toList();
    return [code, ...rest];
  }

  void _bringToFront(String code, {bool notifyParent = true}) {
    final normalized = code.toUpperCase();
    if (!_allCurrencies.contains(normalized)) return;
    if (_deckOrder.first == normalized) return;

    HapticFeedback.selectionClick();
    setState(() {
      final updated = List<String>.from(_deckOrder)
        ..remove(normalized)
        ..insert(0, normalized);
      _deckOrder = updated;
    });

    if (notifyParent) {
      widget.onCurrencySelected(normalized);
    }
  }

  void _cycleNextCard() {
    if (_deckOrder.length < 2) return;
    _bringToFront(_deckOrder[1]);
  }

  double _nativeBalanceFor(String code) {
    return switch (code) {
      'VES' => widget.vesBalance,
      'USDT' => widget.usdtBalance,
      _ => widget.usdBalance,
    };
  }

  String _subtitleFor(String code) {
    return switch (code) {
      'VES' => 'VES · Bolívares',
      'USDT' => 'USDT · Cripto',
      _ => 'USD · Dólares',
    };
  }

  List<Color> _gradientFor(String code) {
    return switch (code) {
      'VES' => const [Color(0xFF06132E), Color(0xFF0E2958)],
      'USDT' => const [Color(0xFF059669), Color(0xFF0EA57A)],
      _ => const [KaudalColors.electricBlue, Color(0xFF0048CC)],
    };
  }

  Color _shadowColorFor(String code) {
    return switch (code) {
      'VES' => KaudalColors.navy,
      'USDT' => KaudalColors.emerald,
      _ => KaudalColors.electricBlue,
    };
  }

  Color _accentPillTextFor(String code) {
    return switch (code) {
      'VES' => KaudalColors.sky,
      'USDT' => const Color(0xFFA7F3D0),
      _ => const Color(0xFFDBEAFE),
    };
  }

  @override
  Widget build(BuildContext context) {
    // Pintamos de atrás hacia adelante (slot 2 -> slot 1 -> slot 0 frontal)
    // manteniendo una Key estable por moneda para que AnimatedPositioned + AnimatedScale
    // interpolen suavemente la posición física y profundidad de cada tarjeta.
    final paintOrder = _deckOrder.reversed.toList();

    return Column(
      children: [
        // Chips sincronizados bidireccionalmente (tocar un chip trae esa tarjeta al frente)
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: _allCurrencies.map((code) {
            final isFront = _deckOrder.first == code;
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: GestureDetector(
                onTap: () => _bringToFront(code),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  padding: EdgeInsets.symmetric(
                    horizontal: isFront ? 15 : 13,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: isFront
                        ? KaudalColors.electricBlue
                        : context.kdCard,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: isFront
                          ? KaudalColors.electricBlue
                          : context.kdBorder,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        width: 7,
                        height: 7,
                        decoration: BoxDecoration(
                          color: isFront
                              ? KaudalColors.white
                              : switch (code) {
                                  'VES' => KaudalColors.sky,
                                  'USDT' => KaudalColors.emerald,
                                  _ => KaudalColors.electricBlue,
                                },
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        code,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.2,
                          color: isFront
                              ? KaudalColors.white
                              : context.kdTextSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 12),

        // Mazo físico interactivo de 3 tarjetas con animación de profundidad
        RepaintBoundary(
          child: SizedBox(
            height: 248,
            width: double.infinity,
            child: Stack(
              clipBehavior: Clip.none,
              children: paintOrder.map((code) {
                final slot = _deckOrder.indexOf(code); // 0=frente, 1=media, 2=fondo
                final isFront = slot == 0;
                final double topOffset = switch (slot) {
                  0 => 66.0,
                  1 => 32.0,
                  _ => 0.0,
                };
                final double scale = switch (slot) {
                  0 => 1.0,
                  1 => 0.955,
                  _ => 0.91,
                };
                final double opacity = switch (slot) {
                  0 => 1.0,
                  1 => 0.94,
                  _ => 0.86,
                };

                return AnimatedPositioned(
                  key: ValueKey('deck_card_$code'),
                  duration: const Duration(milliseconds: 340),
                  curve: Curves.easeOutCubic,
                  top: topOffset,
                  left: 0,
                  right: 0,
                  height: 180,
                  child: AnimatedScale(
                    scale: scale,
                    alignment: Alignment.topCenter,
                    duration: const Duration(milliseconds: 340),
                    curve: Curves.easeOutCubic,
                    child: AnimatedOpacity(
                      opacity: opacity,
                      duration: const Duration(milliseconds: 260),
                      curve: Curves.easeOutCubic,
                      child: GestureDetector(
                        onTap: isFront
                            ? widget.onOpenAccounts
                            : () => _bringToFront(code),
                        onVerticalDragEnd: isFront
                            ? (details) {
                                final v = details.primaryVelocity ?? 0;
                                if (v.abs() > 220) {
                                  _cycleNextCard();
                                }
                              }
                            : null,
                        child: _CurrencyDeckCard(
                          code: code,
                          isFront: isFront,
                          title: _subtitleFor(code),
                          gradientColors: _gradientFor(code),
                          shadowColor: _shadowColorFor(code),
                          accentTextColor: _accentPillTextFor(code),
                          nativeBalance: _nativeBalanceFor(code),
                          totalDisplayBalance: widget.totalDisplayBalance,
                          deltaDisplay: widget.deltaDisplay,
                          rateText: code == 'USDT'
                              ? KaudalFormatters.formatRate(
                                  widget.usdtToVesRate,
                                  'USDT',
                                )
                              : KaudalFormatters.formatRate(
                                  widget.usdToVesRate,
                                  'USD',
                                ),
                          hideBalance: widget.hideBalance,
                          userName: widget.userName,
                          onToggleHide: widget.onToggleHide,
                          onAddPressed: widget.onAddPressed,
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ),
      ],
    );
  }
}

class _CurrencyDeckCard extends StatelessWidget {
  const _CurrencyDeckCard({
    required this.code,
    required this.isFront,
    required this.title,
    required this.gradientColors,
    required this.shadowColor,
    required this.accentTextColor,
    required this.nativeBalance,
    required this.totalDisplayBalance,
    required this.deltaDisplay,
    required this.rateText,
    required this.hideBalance,
    required this.userName,
    required this.onToggleHide,
    required this.onAddPressed,
  });

  final String code;
  final bool isFront;
  final String title;
  final List<Color> gradientColors;
  final Color shadowColor;
  final Color accentTextColor;
  final double nativeBalance;
  final double totalDisplayBalance;
  final double deltaDisplay;
  final String rateText;
  final bool hideBalance;
  final String userName;
  final VoidCallback onToggleHide;
  final VoidCallback onAddPressed;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
      padding: const EdgeInsets.fromLTRB(20, 14, 18, 15),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: gradientColors,
        ),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(
          color: code == 'VES'
              ? KaudalColors.sky.withValues(alpha: isFront ? 0.38 : 0.24)
              : KaudalColors.white.withValues(alpha: isFront ? 0.22 : 0.12),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: shadowColor.withValues(alpha: isFront ? 0.30 : 0.14),
            blurRadius: isFront ? 22 : 10,
            offset: Offset(0, isFront ? 10 : 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Franja superior siempre visible (incluso cuando la tarjeta está atrás en la pila)
          Row(
            children: [
              Text(
                title,
                style: TextStyle(
                  color: accentTextColor,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.2,
                ),
              ),
              const Spacer(),
              if (!isFront)
                Text(
                  KaudalFormatters.formatMoney(
                    nativeBalance,
                    code,
                    hidden: hideBalance,
                  ),
                  style: const TextStyle(
                    color: KaudalColors.white,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                )
              else ...[
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: KaudalColors.white.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    rateText,
                    style: const TextStyle(
                      color: KaudalColors.white,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                GestureDetector(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    onToggleHide();
                  },
                  child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: Icon(
                      hideBalance
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      color: KaudalColors.white.withValues(alpha: 0.9),
                      size: 18,
                    ),
                  ),
                ),
              ],
            ],
          ),

          const Spacer(),

          // Contenido principal con transición suave de balance
          IgnorePointer(
            ignoring: !isFront,
            child: AnimatedOpacity(
              opacity: isFront ? 1.0 : 0.0,
              duration: const Duration(milliseconds: 200),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Balance total en $code',
                    style: TextStyle(
                      color: KaudalColors.white.withValues(alpha: 0.78),
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    transitionBuilder: (child, anim) {
                      return FadeTransition(
                        opacity: anim,
                        child: SlideTransition(
                          position: Tween<Offset>(
                            begin: const Offset(0, 0.12),
                            end: Offset.zero,
                          ).animate(anim),
                          child: child,
                        ),
                      );
                    },
                    child: FittedBox(
                      key: ValueKey(
                        '${code}_${totalDisplayBalance.toStringAsFixed(2)}_$hideBalance',
                      ),
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        KaudalFormatters.formatMoney(
                          totalDisplayBalance,
                          code,
                          hidden: hideBalance,
                        ),
                        style: const TextStyle(
                          color: KaudalColors.white,
                          fontSize: 31,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -1.1,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          const Spacer(),

          // Fila inferior: saldo nativo + delta | botón "+ Agregar"
          IgnorePointer(
            ignoring: !isFront,
            child: AnimatedOpacity(
              opacity: isFront ? 1.0 : 0.0,
              duration: const Duration(milliseconds: 200),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'En $code: ${KaudalFormatters.formatMoney(nativeBalance, code, hidden: hideBalance)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: KaudalColors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          '${deltaDisplay >= 0 ? '↑' : '↓'} ${KaudalFormatters.formatMoney(deltaDisplay.abs(), code, hidden: hideBalance)} vs mes pasado',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: KaudalColors.white.withValues(alpha: 0.78),
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: () {
                      HapticFeedback.lightImpact();
                      onAddPressed();
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 9,
                      ),
                      decoration: BoxDecoration(
                        color: code == 'VES'
                            ? KaudalColors.electricBlue
                            : KaudalColors.navy,
                        borderRadius: BorderRadius.circular(22),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.add_circle_rounded,
                            color: KaudalColors.white,
                            size: 16,
                          ),
                          SizedBox(width: 6),
                          Text(
                            'Agregar',
                            style: TextStyle(
                              color: KaudalColors.white,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
