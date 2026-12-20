import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kaudal_app/core/theme/kaudal_theme.dart';
import 'package:kaudal_app/data/database/kaudal_database.dart';
import 'package:kaudal_app/data/local/session_storage.dart';
import 'package:kaudal_app/data/repositories/sqlite_finance_repository.dart';
import 'package:kaudal_app/presentation/providers/finance_provider.dart';
import 'package:kaudal_app/presentation/screens/auth/auth_screen.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  testWidgets('AuthScreen abre primero en Registro y alterna a Iniciar sesión', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final db = KaudalDatabase.forTesting(inMemoryDatabasePath);
    final provider = FinanceProvider(
      repository: SqliteFinanceRepository(database: db),
      sessionStorage: SessionStorage(),
    );

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: provider,
        child: MaterialApp(
          theme: KaudalTheme.light,
          home: const AuthScreen(),
        ),
      ),
    );

    // Abre primero en Registro
    expect(find.text('Crear cuenta'), findsWidgets);
    expect(find.text('Nombre completo'), findsOneWidget);

    // Alterna a Iniciar sesión (desplaza el botón a la vista en viewport 800x600)
    final toggleButton = find.byType(TextButton);
    await tester.ensureVisible(toggleButton);
    await tester.pumpAndSettle();
    await tester.tap(toggleButton);
    await tester.pumpAndSettle();

    expect(find.text('Iniciar sesión'), findsWidgets);
    expect(find.text('Nombre completo'), findsNothing);

    await db.close();
  });
}
