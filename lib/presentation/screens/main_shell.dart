import 'package:flutter/material.dart';

import '../../core/theme/kaudal_colors.dart';
import 'home/home_screen.dart';
import 'menu/menu_screen.dart';
import 'plan/plan_screen.dart';
import 'transactions/transaction_form_sheet.dart';

/// Navegación principal de 3 pestañas estilo Rial (Inicio, Plan, Menú)
/// con botón flotante (+) en Azul Eléctrico (#0066FF) para registro sin fricción.
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _currentIndex = 0;
  int _planSubTab = 0;

  void _openPlanTab(int subTab) {
    setState(() {
      _planSubTab = subTab;
      _currentIndex = 1;
    });
  }

  void _openMenuTab() {
    setState(() => _currentIndex = 2);
  }

  @override
  Widget build(BuildContext context) {
    final screens = [
      HomeScreen(
        onOpenPlanTab: _openPlanTab,
        onOpenMenuTab: _openMenuTab,
      ),
      PlanScreen(initialTabIndex: _planSubTab),
      MenuScreen(onOpenPlanTab: _openPlanTab),
    ];

    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: screens,
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => showTransactionFormSheet(context),
        backgroundColor: KaudalColors.electricBlue,
        foregroundColor: KaudalColors.white,
        elevation: 4,
        shape: const CircleBorder(),
        tooltip: 'Nuevo movimiento',
        child: const Icon(Icons.add_rounded, size: 30),
      ),
      bottomNavigationBar: NavigationBarTheme(
        data: NavigationBarThemeData(
          backgroundColor: KaudalColors.white,
          indicatorColor: KaudalColors.electricBlueSoft,
          labelTextStyle: WidgetStateProperty.resolveWith((states) {
            final selected = states.contains(WidgetState.selected);
            return TextStyle(
              fontSize: 12,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              color: selected
                  ? KaudalColors.electricBlue
                  : KaudalColors.textMuted,
            );
          }),
          iconTheme: WidgetStateProperty.resolveWith((states) {
            final selected = states.contains(WidgetState.selected);
            return IconThemeData(
              color: selected
                  ? KaudalColors.electricBlue
                  : KaudalColors.textMuted,
              size: 24,
            );
          }),
        ),
        child: Container(
          decoration: const BoxDecoration(
            border: Border(top: BorderSide(color: KaudalColors.border)),
          ),
          child: NavigationBar(
            selectedIndex: _currentIndex,
            height: 68,
            onDestinationSelected: (index) =>
                setState(() => _currentIndex = index),
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.home_outlined),
                selectedIcon: Icon(Icons.home_rounded),
                label: 'Inicio',
              ),
              NavigationDestination(
                icon: Icon(Icons.pie_chart_outline_rounded),
                selectedIcon: Icon(Icons.pie_chart_rounded),
                label: 'Plan',
              ),
              NavigationDestination(
                icon: Icon(Icons.grid_view_outlined),
                selectedIcon: Icon(Icons.grid_view_rounded),
                label: 'Menú',
              ),
            ],
          ),
        ),
      ),
    );
  }
}
