import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

class KaudalDatabase {
  KaudalDatabase._internal({this.customPath});

  static final KaudalDatabase instance = KaudalDatabase._internal();

  /// Constructor para pruebas unitarias (permite usar `inMemoryDatabasePath`).
  factory KaudalDatabase.forTesting(String path) =>
      KaudalDatabase._internal(customPath: path);

  final String? customPath;
  Database? _db;

  static const String dbName = 'kaudal_finance.db';
  static const int dbVersion = 1;

  Future<Database> get database async {
    if (_db != null && _db!.isOpen) return _db!;
    _db = await _open();
    return _db!;
  }

  Future<Database> _open() async {
    final String path;
    if (customPath != null) {
      path = customPath!;
    } else {
      final dbDir = await getDatabasesPath();
      path = p.join(dbDir, dbName);
    }

    return openDatabase(
      path,
      version: dbVersion,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: _onCreate,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE users (
        id TEXT PRIMARY KEY,
        full_name TEXT NOT NULL,
        email TEXT NOT NULL UNIQUE,
        password_hash TEXT NOT NULL,
        preferred_currency TEXT NOT NULL DEFAULT 'USD',
        ant_expense_threshold_usd REAL NOT NULL DEFAULT 10.0,
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE fx_rates (
        id TEXT PRIMARY KEY,
        user_id TEXT NOT NULL,
        base_currency TEXT NOT NULL,
        quote_currency TEXT NOT NULL,
        rate REAL NOT NULL,
        source_label TEXT NOT NULL DEFAULT 'Manual',
        effective_at TEXT NOT NULL,
        FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE INDEX idx_fx_rates_user_pair
      ON fx_rates (user_id, base_currency, quote_currency, effective_at DESC)
    ''');

    await db.execute('''
      CREATE TABLE transactions (
        id TEXT PRIMARY KEY,
        user_id TEXT NOT NULL,
        type TEXT NOT NULL,
        amount REAL NOT NULL,
        currency TEXT NOT NULL,
        fx_rate_to_usd REAL NOT NULL,
        fx_rate_ves_per_usd REAL NOT NULL,
        amount_usd REAL NOT NULL,
        category TEXT NOT NULL,
        account_name TEXT NOT NULL DEFAULT 'Efectivo',
        note TEXT NOT NULL DEFAULT '',
        occurred_at TEXT NOT NULL,
        is_ant_expense INTEGER NOT NULL DEFAULT 0,
        related_debt_id TEXT,
        related_pocket_id TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE INDEX idx_transactions_user_date
      ON transactions (user_id, occurred_at DESC)
    ''');

    await db.execute('''
      CREATE INDEX idx_transactions_user_type
      ON transactions (user_id, type)
    ''');

    await db.execute('''
      CREATE TABLE debts (
        id TEXT PRIMARY KEY,
        user_id TEXT NOT NULL,
        direction TEXT NOT NULL,
        title TEXT NOT NULL,
        counterparty TEXT NOT NULL,
        total_amount REAL NOT NULL,
        paid_amount REAL NOT NULL DEFAULT 0.0,
        currency TEXT NOT NULL,
        fx_rate_to_usd REAL NOT NULL,
        frequency TEXT NOT NULL,
        installment_count INTEGER NOT NULL DEFAULT 1,
        start_date TEXT NOT NULL,
        notes TEXT NOT NULL DEFAULT '',
        status TEXT NOT NULL DEFAULT 'active',
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE INDEX idx_debts_user_direction
      ON debts (user_id, direction, status)
    ''');

    await db.execute('''
      CREATE TABLE installments (
        id TEXT PRIMARY KEY,
        debt_id TEXT NOT NULL,
        user_id TEXT NOT NULL,
        installment_number INTEGER NOT NULL,
        due_date TEXT NOT NULL,
        amount REAL NOT NULL,
        paid_amount REAL NOT NULL DEFAULT 0.0,
        is_paid INTEGER NOT NULL DEFAULT 0,
        paid_at TEXT,
        FOREIGN KEY (debt_id) REFERENCES debts (id) ON DELETE CASCADE,
        FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE INDEX idx_installments_debt_order
      ON installments (debt_id, installment_number ASC)
    ''');

    await db.execute('''
      CREATE TABLE debt_payments (
        id TEXT PRIMARY KEY,
        debt_id TEXT NOT NULL,
        installment_id TEXT,
        user_id TEXT NOT NULL,
        amount REAL NOT NULL,
        currency TEXT NOT NULL,
        fx_rate_to_usd REAL NOT NULL,
        note TEXT NOT NULL DEFAULT '',
        paid_at TEXT NOT NULL,
        FOREIGN KEY (debt_id) REFERENCES debts (id) ON DELETE CASCADE,
        FOREIGN KEY (installment_id) REFERENCES installments (id) ON DELETE SET NULL,
        FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE INDEX idx_debt_payments_debt
      ON debt_payments (debt_id, paid_at DESC)
    ''');

    await db.execute('''
      CREATE TABLE pockets (
        id TEXT PRIMARY KEY,
        user_id TEXT NOT NULL,
        name TEXT NOT NULL,
        target_amount REAL NOT NULL,
        current_amount REAL NOT NULL DEFAULT 0.0,
        currency TEXT NOT NULL,
        color_hex TEXT NOT NULL DEFAULT '#0066FF',
        icon_name TEXT NOT NULL DEFAULT 'savings',
        target_date TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE INDEX idx_pockets_user
      ON pockets (user_id, created_at DESC)
    ''');
  }

  Future<void> close() async {
    if (_db != null && _db!.isOpen) {
      await _db!.close();
      _db = null;
    }
  }
}
