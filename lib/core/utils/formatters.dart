import 'package:intl/intl.dart';

abstract final class KaudalFormatters {
  static String currencySymbol(String currency) {
    return switch (currency.toUpperCase()) {
      'VES' => 'Bs',
      'USDT' => 'USDT',
      _ => '\$',
    };
  }

  static String currencyLabel(String currency) {
    return switch (currency.toUpperCase()) {
      'VES' => 'Bolívares',
      'USDT' => 'USDT',
      _ => 'Dólares',
    };
  }

  static String formatMoney(
    double amount,
    String currency, {
    bool showSign = false,
    bool hidden = false,
  }) {
    final code = currency.toUpperCase();
    final symbol = currencySymbol(code);
    if (hidden) {
      return '$symbol ••••';
    }

    final signPrefix = showSign
        ? (amount > 0 ? '+' : (amount < 0 ? '-' : ''))
        : (amount < 0 ? '-' : '');
    final absValue = amount.abs();

    if (code == 'VES') {
      final formatter = NumberFormat('#,##0.00', 'es_VE');
      return '$signPrefix$symbol ${formatter.format(absValue)}';
    }
    if (code == 'USDT') {
      final formatter = NumberFormat('#,##0.00', 'en_US');
      return '$signPrefix${formatter.format(absValue)} USDT';
    }
    final formatter = NumberFormat('#,##0.00', 'en_US');
    return '$signPrefix$symbol ${formatter.format(absValue)}';
  }

  static String formatRate(double vesPerUnit, String baseCurrency) {
    final formatter = NumberFormat('#,##0.00', 'es_VE');
    final unit = baseCurrency.toUpperCase() == 'USDT' ? 'USDT' : '\$';
    return 'Bs ${formatter.format(vesPerUnit)} / $unit';
  }

  static String formatShortDate(DateTime date) {
    return DateFormat('dd MMM yyyy', 'es_VE').format(date);
  }

  static String formatDayMonth(DateTime date) {
    return DateFormat('dd MMM', 'es_VE').format(date);
  }

  static String formatMonthYear(DateTime date) {
    final raw = DateFormat('MMMM yyyy', 'es_VE').format(date);
    if (raw.isEmpty) return raw;
    return '${raw[0].toUpperCase()}${raw.substring(1)}';
  }

  static String formatTimestamp(DateTime date) {
    return DateFormat("dd MMM 'a las' h:mm a", 'es_VE').format(date);
  }

  static String initials(String fullName) {
    final parts = fullName
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'KD';
    if (parts.length == 1) {
      return parts.first.substring(0, parts.first.length >= 2 ? 2 : 1).toUpperCase();
    }
    return '${parts.first[0]}${parts[1][0]}'.toUpperCase();
  }

  static String maskEmail(String email) {
    final parts = email.split('@');
    if (parts.length != 2) return email;
    final local = parts.first;
    final visible = local.length <= 3 ? local.substring(0, 1) : local.substring(0, 3);
    return '$visible***@${parts.last}';
  }
}
