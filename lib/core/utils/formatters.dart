import 'package:intl/intl.dart';

/// Formateadores cacheados estáticamente para evitar crear objetos
/// [NumberFormat] o [DateFormat] dentro de `build()` en cada frame.
abstract final class KaudalFormatters {
  static final NumberFormat _vesFormat = NumberFormat('#,##0.00', 'es_VE');
  static final NumberFormat _usFormat = NumberFormat('#,##0.00', 'en_US');

  static DateFormat? _shortDateFormat;
  static DateFormat? _dayMonthFormat;
  static DateFormat? _monthYearFormat;
  static DateFormat? _timestampFormat;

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
      return '$signPrefix$symbol ${_vesFormat.format(absValue)}';
    }
    if (code == 'USDT') {
      return '$signPrefix${_usFormat.format(absValue)} USDT';
    }
    return '$signPrefix$symbol ${_usFormat.format(absValue)}';
  }

  static String formatRate(double vesPerUnit, String baseCurrency) {
    final unit = baseCurrency.toUpperCase() == 'USDT' ? 'USDT' : '\$';
    return 'Bs ${_vesFormat.format(vesPerUnit)} / $unit';
  }

  static String formatShortDate(DateTime date) {
    _shortDateFormat ??= DateFormat('dd MMM yyyy', 'es_VE');
    return _shortDateFormat!.format(date);
  }

  static String formatDayMonth(DateTime date) {
    _dayMonthFormat ??= DateFormat('dd MMM', 'es_VE');
    return _dayMonthFormat!.format(date);
  }

  static String formatMonthYear(DateTime date) {
    _monthYearFormat ??= DateFormat('MMMM yyyy', 'es_VE');
    final raw = _monthYearFormat!.format(date);
    if (raw.isEmpty) return raw;
    return '${raw[0].toUpperCase()}${raw.substring(1)}';
  }

  static String formatTimestamp(DateTime date) {
    _timestampFormat ??= DateFormat("dd MMM 'a las' h:mm a", 'es_VE');
    return _timestampFormat!.format(date);
  }

  static String initials(String fullName) {
    final parts = fullName
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'KD';
    if (parts.length == 1) {
      return parts.first
          .substring(0, parts.first.length >= 2 ? 2 : 1)
          .toUpperCase();
    }
    return '${parts.first[0]}${parts[1][0]}'.toUpperCase();
  }

  static String maskEmail(String email) {
    final parts = email.split('@');
    if (parts.length != 2) return email;
    final local = parts.first;
    final visible =
        local.length <= 3 ? local.substring(0, 1) : local.substring(0, 3);
    return '$visible***@${parts.last}';
  }
}
