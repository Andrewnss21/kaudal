import 'package:flutter/material.dart';

import '../../core/theme/kaudal_colors.dart';

/// Toggle segmentado estilo Magpie (`Ingresos` / `Egresos` u otras opciones)
/// en cápsula plana con píldora activa oscura/azul eléctrico.
class MagpieSegmentedToggle<T> extends StatelessWidget {
  const MagpieSegmentedToggle({
    super.key,
    required this.options,
    required this.selected,
    required this.onChanged,
  });

  final List<({T value, String label})> options;
  final T selected;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: context.kdCard,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: context.kdBorder),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: options.map((opt) {
          final isSelected = opt.value == selected;
          final activeBg =
              isDark ? KaudalColors.electricBlue : KaudalColors.navy;

          return InkWell(
            onTap: () => onChanged(opt.value),
            borderRadius: BorderRadius.circular(24),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOutCubic,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 9),
              decoration: BoxDecoration(
                color: isSelected ? activeBg : Colors.transparent,
                borderRadius: BorderRadius.circular(24),
              ),
              child: Text(
                opt.label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: isSelected
                      ? KaudalColors.white
                      : context.kdTextSecondary,
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

/// Botón circular de navegación o acción secundaria estilo Magpie.
class MagpieCircleButton extends StatelessWidget {
  const MagpieCircleButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.tooltip,
    this.badgeDot = false,
  });

  final IconData icon;
  final VoidCallback onTap;
  final String? tooltip;
  final bool badgeDot;

  @override
  Widget build(BuildContext context) {
    final button = InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(22),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: context.kdCard,
              shape: BoxShape.circle,
              border: Border.all(color: context.kdBorder),
            ),
            child: Icon(icon, size: 19, color: context.kdTextPrimary),
          ),
          if (badgeDot)
            Positioned(
              right: 2,
              top: 2,
              child: Container(
                width: 9,
                height: 9,
                decoration: BoxDecoration(
                  color: KaudalColors.rose,
                  shape: BoxShape.circle,
                  border: Border.all(color: context.kdCard, width: 1.5),
                ),
              ),
            ),
        ],
      ),
    );

    if (tooltip == null) return button;
    return Tooltip(message: tooltip!, child: button);
  }
}

/// Fila de perfil/ajustes estilo Magpie: tarjeta plana, ícono en contenedor suave,
/// título + subtítulo y flecha derecha.
class MagpieSettingsTile extends StatelessWidget {
  const MagpieSettingsTile({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.onTap,
    this.trailing,
    this.iconColor,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;
  final Widget? trailing;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
        decoration: BoxDecoration(
          color: context.kdCard,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: context.kdBorder),
        ),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: context.kdSurfaceMuted,
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                size: 20,
                color: iconColor ?? context.kdTextPrimary,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: context.kdTextPrimary,
                      letterSpacing: -0.2,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12.5,
                      color: context.kdTextSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            trailing ??
                Icon(
                  Icons.chevron_right_rounded,
                  size: 20,
                  color: context.kdTextMuted,
                ),
          ],
        ),
      ),
    );
  }
}

/// Manija superior estándar para todos los bottom sheets estilo Magpie.
class MagpieSheetHandle extends StatelessWidget {
  const MagpieSheetHandle({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: 42,
        height: 4.5,
        margin: const EdgeInsets.only(bottom: 14),
        decoration: BoxDecoration(
          color: context.kdBorder,
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }
}
