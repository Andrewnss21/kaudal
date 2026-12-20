import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';

import 'core/theme/kaudal_colors.dart';
import 'core/theme/kaudal_theme.dart';
import 'data/local/session_storage.dart';
import 'data/repositories/sqlite_finance_repository.dart';
import 'presentation/providers/finance_provider.dart';
import 'presentation/screens/auth/auth_screen.dart';
import 'presentation/screens/main_shell.dart';
import 'presentation/widgets/kaudal_logo.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('es_VE', null);
  runApp(const KaudalApp());
}

class KaudalApp extends StatelessWidget {
  const KaudalApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<FinanceProvider>(
      create: (_) => FinanceProvider(
        repository: SqliteFinanceRepository(),
        sessionStorage: SessionStorage(),
      )..bootstrap(),
      child: MaterialApp(
        title: 'Kaudal',
        debugShowCheckedModeBanner: false,
        theme: KaudalTheme.light,
        locale: const Locale('es', 'VE'),
        supportedLocales: const [
          Locale('es', 'VE'),
          Locale('es'),
          Locale('en', 'US'),
        ],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: const _AuthGate(),
      ),
    );
  }
}

class _AuthGate extends StatelessWidget {
  const _AuthGate();

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<FinanceProvider>();

    if (provider.isBootstrapping) {
      return const Scaffold(
        backgroundColor: KaudalColors.navy,
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              KaudalLogo(darkSurface: true, size: 36),
              SizedBox(height: 20),
              SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: KaudalColors.sky,
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (!provider.isAuthenticated) {
      return const AuthScreen();
    }

    return const MainShell();
  }
}
