import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/kaudal_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/validators.dart';
import '../../providers/finance_provider.dart';
import '../../widgets/kaudal_logo.dart';
import '../../widgets/magpie_widgets.dart';
import '../accounts/accounts_screen.dart';
import '../calculator/fx_calculator_screen.dart';
import '../plan/debt_form_screen.dart';
import 'backup_export_screen.dart';

/// Pantalla Perfil / Menú inspirada en Magpie con identidad Kaudal:
/// - Avatar centrado + nombre y correo.
/// - Banner de Balance Total en Azul Eléctrico (#0066FF) con flecha diagonal.
/// - Lista de ajustes en tarjetas planas con íconos circulares y switch de Modo Oscuro.
class MenuScreen extends StatelessWidget {
  const MenuScreen({
    super.key,
    required this.onOpenPlanTab,
  });

  final ValueChanged<int> onOpenPlanTab;

  Future<void> _showEditProfileDialog(BuildContext context) async {
    final provider = context.read<FinanceProvider>();
    final ctrl =
        TextEditingController(text: provider.currentUser?.fullName ?? '');
    final formKey = GlobalKey<FormState>();

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Información personal'),
        content: Form(
          key: formKey,
          child: TextFormField(
            controller: ctrl,
            validator: KaudalValidators.fullName,
            decoration: const InputDecoration(labelText: 'Nombre completo'),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () {
              if (formKey.currentState?.validate() ?? false) {
                Navigator.of(ctx).pop(true);
              }
            },
            child: const Text('Guardar'),
          ),
        ],
      ),
    );

    if (saved == true && context.mounted) {
      await provider.updateUserName(ctrl.text.trim());
    }
    ctrl.dispose();
  }

  Future<void> _confirmLogout(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cerrar sesión'),
        content: const Text(
          'Tus datos permanecen guardados localmente en SQLite. Podrás volver a iniciar sesión cuando quieras.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: KaudalColors.rose),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Cerrar sesión'),
          ),
        ],
      ),
    );
    if (ok == true && context.mounted) {
      await context.read<FinanceProvider>().logout();
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<FinanceProvider>();
    final user = provider.currentUser;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Perfil'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: MagpieCircleButton(
              icon: Icons.logout_rounded,
              tooltip: 'Cerrar sesión',
              onTap: () => _confirmLogout(context),
            ),
          ),
        ],
      ),
      body: ListView(
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        padding: const EdgeInsets.fromLTRB(18, 6, 18, 124),
        children: [
          // Avatar centrado estilo Magpie
          Column(
            children: [
              Container(
                width: 82,
                height: 82,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      KaudalColors.navy,
                      KaudalColors.electricBlue,
                    ],
                  ),
                  border: Border.all(color: context.kdBorder, width: 2),
                ),
                alignment: Alignment.center,
                child: Text(
                  KaudalFormatters.initials(user?.fullName ?? 'KD'),
                  style: const TextStyle(
                    color: KaudalColors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                user?.fullName ?? 'Usuario Kaudal',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 3),
              Text(
                KaudalFormatters.maskEmail(user?.email ?? ''),
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ],
          ),
          const SizedBox(height: 18),

          // Tarjeta banner de Balance Total estilo Magpie en Azul Eléctrico Kaudal (#0066FF)
          InkWell(
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const AccountsScreen()),
            ),
            borderRadius: BorderRadius.circular(22),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    KaudalColors.electricBlue,
                    Color(0xFF0048CC),
                  ],
                ),
                borderRadius: BorderRadius.circular(22),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Balance total',
                          style: TextStyle(
                            color: KaudalColors.white.withValues(alpha: 0.78),
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          KaudalFormatters.formatMoney(
                            provider.totalBalanceInDisplayCurrency,
                            provider.displayCurrency,
                            hidden: provider.hideBalance,
                          ),
                          style: const TextStyle(
                            color: KaudalColors.white,
                            fontSize: 26,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.8,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: KaudalColors.white.withValues(alpha: 0.18),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.north_east_rounded,
                      color: KaudalColors.white,
                      size: 20,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Lista de tarjetas de configuración estilo Magpie
          MagpieSettingsTile(
            icon: provider.isDarkMode
                ? Icons.dark_mode_rounded
                : Icons.light_mode_rounded,
            iconColor: provider.isDarkMode
                ? KaudalColors.sky
                : KaudalColors.electricBlue,
            title: 'Modo oscuro',
            subtitle: provider.isDarkMode
                ? 'Paleta nocturna Kaudal activa'
                : 'Cambiar a interfaz oscura',
            onTap: () => provider.toggleDarkMode(!provider.isDarkMode),
            trailing: Switch.adaptive(
              value: provider.isDarkMode,
              activeTrackColor: KaudalColors.electricBlue,
              onChanged: provider.toggleDarkMode,
            ),
          ),
          const SizedBox(height: 10),

          MagpieSettingsTile(
            icon: Icons.person_outline_rounded,
            title: 'Información personal',
            subtitle: 'Nombre, correo y preferencias',
            onTap: () => _showEditProfileDialog(context),
          ),
          const SizedBox(height: 10),

          MagpieSettingsTile(
            icon: Icons.account_balance_wallet_outlined,
            title: 'Cuentas y monedas',
            subtitle: 'USD, Bolívares y USDT',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const AccountsScreen()),
            ),
          ),
          const SizedBox(height: 10),

          MagpieSettingsTile(
            icon: Icons.calculate_outlined,
            title: 'Calculadora y tasas FX',
            subtitle:
                '${KaudalFormatters.formatRate(provider.fxRates.usdToVes, 'USD')} · Editable',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const FxCalculatorScreen(),
              ),
            ),
          ),
          const SizedBox(height: 10),

          MagpieSettingsTile(
            icon: Icons.receipt_long_outlined,
            title: 'Deudas y cuotas',
            subtitle: 'Por pagar, por cobrar y abonos parciales',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const DebtFormScreen()),
            ),
          ),
          const SizedBox(height: 10),

          MagpieSettingsTile(
            icon: Icons.radar_rounded,
            iconColor: KaudalColors.amber,
            title: 'Radar de gastos hormiga',
            subtitle: 'Fugas pequeñas repetitivas (7 / 30 días)',
            onTap: () => onOpenPlanTab(2),
          ),
          const SizedBox(height: 10),

          MagpieSettingsTile(
            icon: Icons.download_outlined,
            iconColor: KaudalColors.emerald,
            title: 'Respaldo y exportación',
            subtitle: 'Exportar CSV y JSON 100% offline',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const BackupExportScreen(),
              ),
            ),
          ),
          const SizedBox(height: 10),

          MagpieSettingsTile(
            icon: provider.hideBalance
                ? Icons.visibility_outlined
                : Icons.visibility_off_outlined,
            title: provider.hideBalance ? 'Mostrar saldos' : 'Ocultar saldos',
            subtitle: 'Privacidad rápida en pantalla',
            onTap: provider.toggleHideBalance,
          ),

          const SizedBox(height: 22),
          const Center(child: KaudalLogo(size: 22)),
        ],
      ),
    );
  }
}
