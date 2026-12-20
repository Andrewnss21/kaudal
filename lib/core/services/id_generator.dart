import 'dart:math';

abstract final class IdGenerator {
  static final Random _random = Random.secure();

  static String nextId([String prefix = 'kd']) {
    final nowMicros = DateTime.now().microsecondsSinceEpoch.toRadixString(36);
    final bytes = List<int>.generate(8, (_) => _random.nextInt(256));
    final hex = bytes
        .map((b) => b.toRadixString(16).padLeft(2, '0'))
        .join();
    return '${prefix}_${nowMicros}_$hex';
  }
}
