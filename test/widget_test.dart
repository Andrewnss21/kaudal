import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:kaudal_app/core/theme/app_theme.dart';
import 'package:kaudal_app/data/database/kaudal_database.dart';
import 'package:kaudal_app/data/local/session_storage.dart';
import 'package:kaudal_app/data/repositories/sqlite_finance_repository.dart';
import 'package:kaudal_app/domain/entities/finance_transaction.dart';
import 'package:kaudal_app/presentation/providers/finance_provider.dart';
import 'package:kaudal_app/presentation/screens/auth/auth_screen.dart';
import 'package:kaudal_app/presentation/screens/transactions/transaction_form_sheet.dart';
import 'package:kaudal_app/presentation/widgets/interactive_currency_deck.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('es_VE', null);
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfiNoIsolate;
  });

  testWidgets('AuthScreen abre primero en Registro, muestra logo y alterna a Iniciar sesión', (tester) async {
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
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          home: const AuthScreen(),
        ),
      ),
    );

    expect(find.byType(Image), findsOneWidget);
    expect(find.text('Crear cuenta'), findsWidgets);
    expect(find.text('Nombre completo'), findsOneWidget);

    final toggleButton = find.byType(TextButton);
    await tester.ensureVisible(toggleButton);
    await tester.pumpAndSettle();
    await tester.tap(toggleButton);
    await tester.pumpAndSettle();

    expect(find.text('Iniciar sesión'), findsWidgets);
    expect(find.text('Nombre completo'), findsNothing);

    await db.close();
  });

  testWidgets('TransactionFlowScreen navega de teclado numérico a confirmación y éxito', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final db = KaudalDatabase.forTesting(inMemoryDatabasePath);
    final provider = FinanceProvider(
      repository: SqliteFinanceRepository(database: db),
      sessionStorage: SessionStorage(),
    );
    await tester.runAsync(
      () => provider.register(
        fullName: 'Andrés Silva',
        email: 'flow@kaudal.ve',
        password: 'password123',
      ),
    );

    tester.view.physicalSize = const Size(1080, 2200);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: provider,
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          home: const TransactionFlowScreen(
            initialType: TransactionType.expense,
          ),
        ),
      ),
    );

    // Ingresa "25" con el teclado numérico integrado
    await tester.tap(find.text('2'));
    await tester.tap(find.text('5'));
    await tester.pumpAndSettle();

    // Avanza a pantalla de Confirmación tipo recibo
    await tester.tap(find.text('Continuar'));
    await tester.pumpAndSettle();
    expect(find.text('Confirmación'), findsOneWidget);

    // Confirma y espera transición al estado de éxito
    await tester.tap(find.text('Confirmar y guardar'));
    await tester.pumpAndSettle();

    expect(find.text('Movimiento guardado'), findsOneWidget);
    expect(provider.transactions.length, 1);
    expect(provider.transactions.first.amount, 25.0);

    await tester.runAsync(() => db.close());
  });

  test('FinanceProvider persiste themeMode oscuro en SharedPreferences', () async {
    SharedPreferences.setMockInitialValues({});
    final db = KaudalDatabase.forTesting(inMemoryDatabasePath);
    final storage = SessionStorage();
    final provider = FinanceProvider(
      repository: SqliteFinanceRepository(database: db),
      sessionStorage: storage,
    );

    await provider.bootstrap();
    expect(provider.themeMode, ThemeMode.light);

    await provider.toggleDarkMode(true);
    expect(provider.themeMode, ThemeMode.dark);
    expect(await storage.getThemeMode(), ThemeMode.dark);

    final reloaded = FinanceProvider(
      repository: SqliteFinanceRepository(database: db),
      sessionStorage: storage,
    );
    await reloaded.bootstrap();
    expect(reloaded.themeMode, ThemeMode.dark);
    expect(reloaded.isDarkMode, isTrue);

    await db.close();
  });

  testWidgets('InteractiveCurrencyDeck anima y trae al frente la tarjeta tocada y sincroniza chips', (tester) async {
    String selected = 'USD';

    await tester.pumpWidget(
      StatefulBuilder(
        builder: (context, setState) {
          return MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: Padding(
                padding: const EdgeInsets.all(16),
                child: InteractiveCurrencyDeck(
                  activeCurrency: selected,
                  totalDisplayBalance: 100,
                  deltaDisplay: 10,
                  usdBalance: 50,
                  vesBalance: 47370,
                  usdtBalance: 20,
                  usdToVesRate: 947.40,
                  usdtToVesRate: 965.00,
                  hideBalance: false,
                  userName: 'Andrés Silva',
                  onCurrencySelected: (code) => setState(() => selected = code),
                  onToggleHide: () {},
                  onAddPressed: () {},
                  onOpenAccounts: () {},
                ),
              ),
            ),
          );
        },
      ),
    );

    // Inicialmente USD es la tarjeta frontal (top == 66)
    AnimatedPositioned posFor(String code) => tester.widget<AnimatedPositioned>(
          find.byKey(ValueKey('deck_card_$code')),
        );

    expect(posFor('USD').top, 66.0);
    expect(posFor('VES').top, 32.0);
    expect(posFor('USDT').top, 0.0);

    // Tocar el chip USDT trae físicamente la tarjeta USDT al frente
    await tester.tap(find.text('USDT'));
    await tester.pumpAndSettle();

    expect(selected, 'USDT');
    expect(posFor('USDT').top, 66.0);
    expect(posFor('USD').top, 32.0);

    // Tocar la tarjeta trasera VES trae físicamente la tarjeta VES al frente
    await tester.tap(find.text('VES · Bolívares'));
    await tester.pumpAndSettle();

    expect(selected, 'VES');
    expect(posFor('VES').top, 66.0);
    expect(posFor('USDT').top, 32.0);
  });
}
