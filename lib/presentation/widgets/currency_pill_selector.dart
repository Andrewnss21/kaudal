import 'package:flutter/material.dart';

import '../../core/theme/kaudal_colors.dart';

class CurrencyPillSelector extends StatelessWidget {
  const CurrencyPillSelector({
    super.key,
    required this.selectedCurrency,
    required this.onSelected,
    this.darkSurface = true,
    this.currencies = const ['USD', 'VES', 'USDT'],
  });

  final String selectedCurrency;
  final ValueChanged<String> onSelected;
  final bool darkSurface;
  final List<String> currencies;

  @override
  Widget build(BuildContext context) {
    final effectiveDark = darkSurface || context.isDarkMode;

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      alignment: WrapAlignment.center,
      children: currencies.map((code) {
        final isSelected = selectedCurrency.toUpperCase() == code;
        final bg = isSelected
            ? KaudalColors.electricBlue
            : (effectiveDark
                ? Colors.white.withValues(alpha: 0.10)
                : context.kdSurfaceMuted);
        final fg = isSelected
            ? KaudalColors.white
            : (effectiveDark
                ? KaudalColors.darkTextPrimary.withValues(alpha: 0.82)
                : context.kdTextSecondary);

        return InkWell(
          onTap: () => onSelected(code),
          borderRadius: BorderRadius.circular(24),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: isSelected
                    ? KaudalColors.electricBlue
                    : (effectiveDark
                        ? Colors.white.withValues(alpha: 0.12)
                        : context.kdBorder),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _CurrencyBadge(code: code),
                const SizedBox(width: 6),
                Text(
                  code,
                  style: TextStyle(
                    color: fg,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.2,
                  ),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }
}

class _CurrencyBadge extends StatelessWidget {
  const _CurrencyBadge({required this.code});

  final String code;

  @override
  Widget build(BuildContext context) {
    final (Color bg, String label) = switch (code) {
      'VES' => (const Color(0xFFF59E0B), 'Bs'),
      'USDT' => (KaudalColors.emerald, '₮'),
      _ => (KaudalColors.sky, '\$'),
    };
    return Container(
      width: 20,
      height: 20,
      decoration: BoxDecoration(
        color: bg,
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: Text(
        label,
        style: const TextStyle(
          color: KaudalColors.white,
          fontSize: 10,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}
