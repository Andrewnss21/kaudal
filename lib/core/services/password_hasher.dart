import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';

/// Hash de contraseñas con sal criptográfica e iteraciones SHA-256.
/// Nunca almacena contraseñas en texto plano.
abstract final class PasswordHasher {
  static const int _iterations = 10000;
  static const int _saltBytes = 16;

  static String hashPassword(String password) {
    final random = Random.secure();
    final salt = List<int>.generate(_saltBytes, (_) => random.nextInt(256));
    final saltHex = _toHex(salt);
    final digestHex = _stretch(password, salt);
    return 'v1:$saltHex:$digestHex';
  }

  static bool verifyPassword(String password, String storedHash) {
    final parts = storedHash.split(':');
    if (parts.length != 3 || parts[0] != 'v1') return false;

    final salt = _fromHex(parts[1]);
    if (salt == null) return false;

    final expectedHex = parts[2];
    final actualHex = _stretch(password, salt);
    return _constantTimeEquals(expectedHex, actualHex);
  }

  static String _stretch(String password, List<int> salt) {
    final passwordBytes = utf8.encode(password);
    List<int> current = [...salt, ...passwordBytes];
    for (int i = 0; i < _iterations; i++) {
      current = sha256.convert([...salt, ...current]).bytes;
    }
    return _toHex(current);
  }

  static String _toHex(List<int> bytes) {
    final buffer = StringBuffer();
    for (final byte in bytes) {
      buffer.write(byte.toRadixString(16).padLeft(2, '0'));
    }
    return buffer.toString();
  }

  static List<int>? _fromHex(String hex) {
    if (hex.length.isOdd) return null;
    final result = <int>[];
    for (int i = 0; i < hex.length; i += 2) {
      final parsed = int.tryParse(hex.substring(i, i + 2), radix: 16);
      if (parsed == null) return null;
      result.add(parsed);
    }
    return result;
  }

  static bool _constantTimeEquals(String a, String b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (int i = 0; i < a.length; i++) {
      diff |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
    }
    return diff == 0;
  }
}
