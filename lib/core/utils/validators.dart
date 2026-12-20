abstract final class KaudalValidators {
  static final RegExp _emailRegex = RegExp(
    r'^[A-Za-z0-9._%+\-]+@[A-Za-z0-9.\-]+\.[A-Za-z]{2,}$',
  );

  static String? requiredText(String? value, {String label = 'Este campo'}) {
    if (value == null || value.trim().isEmpty) {
      return '$label es obligatorio.';
    }
    return null;
  }

  static String? fullName(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return 'Ingresa tu nombre completo.';
    if (trimmed.length < 2) return 'El nombre es demasiado corto.';
    return null;
  }

  static String? email(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return 'Ingresa tu correo electrónico.';
    if (!_emailRegex.hasMatch(trimmed)) {
      return 'Ingresa un correo electrónico válido.';
    }
    return null;
  }

  static String? password(String? value, {bool isRegister = false}) {
    final raw = value ?? '';
    if (raw.isEmpty) return 'Ingresa tu contraseña.';
    if (isRegister && raw.length < 6) {
      return 'La contraseña debe tener al menos 6 caracteres.';
    }
    return null;
  }

  static double? parseAmount(String? raw) {
    if (raw == null) return null;
    final cleaned = raw.trim().replaceAll(' ', '');
    if (cleaned.isEmpty) return null;

    // Acepta formatos como "1.250,50" (VE) o "1250.50" (US) o "947,40".
    String normalized = cleaned;
    final hasComma = cleaned.contains(',');
    final hasDot = cleaned.contains('.');
    if (hasComma && hasDot) {
      final lastComma = cleaned.lastIndexOf(',');
      final lastDot = cleaned.lastIndexOf('.');
      if (lastComma > lastDot) {
        normalized = cleaned.replaceAll('.', '').replaceAll(',', '.');
      } else {
        normalized = cleaned.replaceAll(',', '');
      }
    } else if (hasComma) {
      normalized = cleaned.replaceAll(',', '.');
    }
    return double.tryParse(normalized);
  }

  static String? positiveAmount(String? value, {String label = 'El monto'}) {
    final parsed = parseAmount(value);
    if (parsed == null) return '$label debe ser un número válido.';
    if (parsed <= 0) return '$label debe ser mayor a 0.';
    return null;
  }

  static String? nonNegativeAmount(String? value, {String label = 'El monto'}) {
    final parsed = parseAmount(value);
    if (parsed == null) return '$label debe ser un número válido.';
    if (parsed < 0) return '$label no puede ser negativo.';
    return null;
  }

  static String? installmentCount(String? value) {
    final count = int.tryParse((value ?? '').trim());
    if (count == null || count < 1) return 'Ingresa al menos 1 cuota.';
    if (count > 60) return 'El máximo permitido es 60 cuotas.';
    return null;
  }
}
