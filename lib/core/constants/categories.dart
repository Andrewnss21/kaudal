import 'package:flutter/material.dart';

import '../theme/kaudal_colors.dart';

class CategoryItem {
  const CategoryItem({
    required this.name,
    required this.icon,
    required this.color,
    required this.isIncome,
    this.isTypicalAntCategory = false,
  });

  final String name;
  final IconData icon;
  final Color color;
  final bool isIncome;
  final bool isTypicalAntCategory;
}

abstract final class KaudalCategories {
  static const List<String> supportedCurrencies = ['USD', 'VES', 'USDT'];

  static const List<String> accounts = [
    'Efectivo',
    'Banco / Pago Móvil',
    'Zelle',
    'Binance',
    'Tarjeta',
    'Otro',
  ];

  static const List<CategoryItem> expenseCategories = [
    CategoryItem(
      name: 'Alimentación',
      icon: Icons.shopping_basket_rounded,
      color: Color(0xFF0066FF),
      isIncome: false,
    ),
    CategoryItem(
      name: 'Café y Snacks',
      icon: Icons.local_cafe_rounded,
      color: Color(0xFFF59E0B),
      isIncome: false,
      isTypicalAntCategory: true,
    ),
    CategoryItem(
      name: 'Transporte',
      icon: Icons.directions_car_rounded,
      color: Color(0xFF38BDF8),
      isIncome: false,
      isTypicalAntCategory: true,
    ),
    CategoryItem(
      name: 'Servicios',
      icon: Icons.bolt_rounded,
      color: Color(0xFF6366F1),
      isIncome: false,
    ),
    CategoryItem(
      name: 'Delivery / Antojos',
      icon: Icons.fastfood_rounded,
      color: Color(0xFFF43F5E),
      isIncome: false,
      isTypicalAntCategory: true,
    ),
    CategoryItem(
      name: 'Salud',
      icon: Icons.medical_services_rounded,
      color: Color(0xFF10B981),
      isIncome: false,
    ),
    CategoryItem(
      name: 'Hogar',
      icon: Icons.home_rounded,
      color: Color(0xFF0EA5E9),
      isIncome: false,
    ),
    CategoryItem(
      name: 'Suscripciones',
      icon: Icons.subscriptions_rounded,
      color: Color(0xFF8B5CF6),
      isIncome: false,
      isTypicalAntCategory: true,
    ),
    CategoryItem(
      name: 'Deudas y Cuotas',
      icon: Icons.receipt_long_rounded,
      color: Color(0xFFE11D48),
      isIncome: false,
    ),
    CategoryItem(
      name: 'Ahorro / Bolsillo',
      icon: Icons.savings_rounded,
      color: Color(0xFF10B981),
      isIncome: false,
    ),
    CategoryItem(
      name: 'Otros gastos',
      icon: Icons.more_horiz_rounded,
      color: KaudalColors.textSecondary,
      isIncome: false,
    ),
  ];

  static const List<CategoryItem> incomeCategories = [
    CategoryItem(
      name: 'Salario / Quincena',
      icon: Icons.work_rounded,
      color: Color(0xFF10B981),
      isIncome: true,
    ),
    CategoryItem(
      name: 'Freelance / Honorarios',
      icon: Icons.laptop_mac_rounded,
      color: Color(0xFF0066FF),
      isIncome: true,
    ),
    CategoryItem(
      name: 'Ventas',
      icon: Icons.storefront_rounded,
      color: Color(0xFF38BDF8),
      isIncome: true,
    ),
    CategoryItem(
      name: 'Remesas',
      icon: Icons.public_rounded,
      color: Color(0xFF6366F1),
      isIncome: true,
    ),
    CategoryItem(
      name: 'Cobro de deuda',
      icon: Icons.handshake_rounded,
      color: Color(0xFF059669),
      isIncome: true,
    ),
    CategoryItem(
      name: 'Otros ingresos',
      icon: Icons.add_circle_outline_rounded,
      color: KaudalColors.emerald,
      isIncome: true,
    ),
  ];

  static List<CategoryItem> all = [
    ...expenseCategories,
    ...incomeCategories,
  ];

  static CategoryItem byName(String name, {bool isIncome = false}) {
    for (final item in all) {
      if (item.name == name) return item;
    }
    return CategoryItem(
      name: name,
      icon: isIncome ? Icons.arrow_upward_rounded : Icons.arrow_downward_rounded,
      color: isIncome ? KaudalColors.emerald : KaudalColors.electricBlue,
      isIncome: isIncome,
    );
  }
}
