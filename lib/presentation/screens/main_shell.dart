import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/kaudal_colors.dart';
import 'home/home_screen.dart';
import 'menu/menu_screen.dart';
import 'plan/plan_screen.dart';
import 'transactions/transactions_screen.dart';

/// Navegación principal estilo Magpie optimizada para máxima fluidez:
/// - Mantiene las pantallas vivas y cacheadas en [IndexedStack] con [RepaintBoundary]
///   para conservar el estado del scroll y evitar reconstrucciones pesadas.
/// - Transición sutil y corta (~200 ms) sin parpadeos al alternar pestañas.
/// - Barra inferior flotante tipo cápsula con retroalimentación háptica.
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell>
    with SingleTickerProviderStateMixin {
  int _currentIndex = 0;
  final ValueNotifier<int> _planSubTabNotifier = ValueNotifier<int>(0);

  late final List<Widget> _cachedScreens;
  late final AnimationController _tabTransitionController;
  late final Animation<double> _fadeAnimation;
  late final Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();
    _cachedScreens = [
      RepaintBoundary(
        child: HomeScreen(
          onOpenActivityTab: _openActivityTab,
          onOpenPlanTab: _openPlanTab,
          onOpenMenuTab: _openMenuTab,
        ),
      ),
      const RepaintBoundary(
        child: TransactionsScreen(embeddedInShell: true),
      ),
      RepaintBoundary(
        child: PlanScreen(tabIndexListenable: _planSubTabNotifier),
      ),
      RepaintBoundary(
        child: MenuScreen(onOpenPlanTab: _openPlanTab),
      ),
    ];

    _tabTransitionController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 195),
      value: 1.0,
    );
    _fadeAnimation = Tween<double>(begin: 0.88, end: 1.0).animate(
      CurvedAnimation(
        parent: _tabTransitionController,
        curve: Curves.easeOutCubic,
      ),
    );
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.012),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _tabTransitionController,
        curve: Curves.easeOutCubic,
      ),
    );
  }

  @override
  void dispose() {
    _planSubTabNotifier.dispose();
    _tabTransitionController.dispose();
    super.dispose();
  }

  void _selectTab(int index) {
    if (_currentIndex == index) return;
    HapticFeedback.selectionClick();
    setState(() => _currentIndex = index);
    _tabTransitionController.forward(from: 0.0);
  }

  void _openActivityTab() => _selectTab(1);

  void _openPlanTab(int subTab) {
    _planSubTabNotifier.value = subTab.clamp(0, 2);
    _selectTab(2);
  }

  void _openMenuTab() => _selectTab(3);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true,
      body: Stack(
        children: [
          FadeTransition(
            opacity: _fadeAnimation,
            child: SlideTransition(
              position: _slideAnimation,
              child: IndexedStack(
                index: _currentIndex,
                children: _cachedScreens,
              ),
            ),
          ),
          Positioned(
            left: 20,
            right: 20,
            bottom: 14,
            child: SafeArea(
              top: false,
              child: Center(
                child: RepaintBoundary(
                  child: _FloatingCapsuleNavBar(
                    currentIndex: _currentIndex,
                    onTap: _selectTab,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FloatingCapsuleNavBar extends StatelessWidget {
  const _FloatingCapsuleNavBar({
    required this.currentIndex,
    required this.onTap,
  });

  final int currentIndex;
  final ValueChanged<int> onTap;

  static const _items = [
    (icon: Icons.home_rounded, label: 'Inicio'),
    (icon: Icons.receipt_long_rounded, label: 'Actividad'),
    (icon: Icons.bar_chart_rounded, label: 'Plan'),
    (icon: Icons.person_rounded, label: 'Perfil'),
  ];

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;
    final capsuleBg = isDark ? KaudalColors.darkSurface : KaudalColors.navy;
    final activePillBg = isDark ? KaudalColors.electricBlue : KaudalColors.white;
    final activeFg = isDark ? KaudalColors.white : KaudalColors.navy;
    final inactiveFg = isDark
        ? KaudalColors.darkTextSecondary
        : KaudalColors.white.withValues(alpha: 0.68);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
      decoration: BoxDecoration(
        color: capsuleBg,
        borderRadius: BorderRadius.circular(36),
        border: Border.all(
          color: isDark
              ? KaudalColors.darkBorder
              : KaudalColors.white.withValues(alpha: 0.08),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: KaudalColors.navy.withValues(alpha: isDark ? 0.45 : 0.24),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: List.generate(_items.length, (index) {
          final item = _items[index];
          final selected = index == currentIndex;

          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => onTap(index),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOutCubic,
                padding: EdgeInsets.symmetric(
                  horizontal: selected ? 16 : 13,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: selected ? activePillBg : Colors.transparent,
                  borderRadius: BorderRadius.circular(28),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      item.icon,
                      size: 20,
                      color: selected ? activeFg : inactiveFg,
                    ),
                    if (selected) ...[
                      const SizedBox(width: 7),
                      Text(
                        item.label,
                        style: TextStyle(
                          color: activeFg,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.2,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}
