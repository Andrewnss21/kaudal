import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/kaudal_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/validators.dart';
import '../../providers/finance_provider.dart';
import '../../widgets/kaudal_logo.dart';
import '../accounts/accounts_screen.dart';
import '../calculator/fx_calculator_screen.dart';
import '../plan/debt_form_screen.dart';
import '../transactions/transactions_screen.dart';
import 'backup_export_screen.dart';

/// Pantalla Menú inspirada en Rial:
/// Encabezado de perfil con avatar inicial, tarjetas de estado/perfil,
/// y cuadrículas limpias de Gestión financiera y Herramientas.
class MenuScreen extends StatelessWidget {
  const MenuScreen({
    super.key,
    required this.onOpenPlanTab,
  });

  final ValueChanged<int> onOpenPlanTab;

  Future<void> _showEditProfileDialog(BuildContext context) async {
    final provider = context.read<FinanceProvider>();
    final ctrl = TextEditingController(text: provider.currentUser?.fullName ?? '');
    final formKey = GlobalKey<FormState>();

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Mi perfil'),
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
        title: const Text('Menú'),
        centerTitle: false,
        actions: [
          IconButton(
            tooltip: 'Cerrar sesión',
            onPressed: () => _confirmLogout(context),
            icon: const Icon(Icons.logout_rounded),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 6, 18, 108),
        children: [
          // Perfil centrado estilo Rial
          Column(
            children: [
              Container(
                width: 82,
                height: 82,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      KaudalColors.navy,
                      KaudalColors.electricBlue,
                    ],
                  ),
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
          const SizedBox(height: 20),

          // Tarjetas dobles superiores estilo Rial
          Row(
            children: [
              Expanded(
                child: _ProfileInfoCard(
                  topWidget: const KaudalLogo(size: 18, darkSurface: false),
                  title: '100% Offline',
                  subtitle: 'SQLite local activo',
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const BackupExportScreen(),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _ProfileInfoCard(
                  topWidget: const Icon(
                    Icons.person_outline_rounded,
                    color: KaudalColors.navy,
                    size: 22,
                  ),
                  title: 'Mi perfil',
                  subtitle: 'Editar tus datos',
                  onTap: () => _showEditProfileDialog(context),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Gestión financiera
          Text(
            'Gestión financiera',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 12,
            runSpacing: 16,
            children: [
              _MenuGridTile(
                icon: Icons.account_balance_wallet_outlined,
                label: 'Cuentas',
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const AccountsScreen(),
                  ),
                ),
              ),
              _MenuGridTile(
                icon: Icons.swap_vert_rounded,
                label: 'Movimientos',
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const TransactionsScreen(),
                  ),
                ),
              ),
              _MenuGridTile(
                icon: Icons.receipt_long_outlined,
                label: 'Deudas y\nCuotas',
                onTap: () => onOpenPlanTab(0),
              ),
              _MenuGridTile(
                icon: Icons.savings_outlined,
                label: 'Bolsillos',
                onTap: () => onOpenPlanTab(1),
              ),
              _MenuGridTile(
                icon: Icons.handshake_outlined,
                label: 'Pagar /\nCobrar',
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const DebtFormScreen(),
                  ),
                ),
              ),
              _MenuGridTile(
                icon: Icons.radar_rounded,
                label: 'Radar\nHormiga',
                badgeColor: KaudalColors.amber,
                onTap: () => onOpenPlanTab(2),
              ),
            ],
          ),
          const SizedBox(height: 26),

          // Herramientas
          Text(
            'Herramientas',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 12,
            runSpacing: 16,
            children: [
              _MenuGridTile(
                icon: Icons.calculate_outlined,
                label: 'Calculadora\nFX',
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const FxCalculatorScreen(),
                  ),
                ),
              ),
              _MenuGridTile(
                icon: Icons.download_rounded,
                label: 'Exportar\nCSV / JSON',
                badgeColor: KaudalColors.electricBlue,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const BackupExportScreen(),
                  ),
                ),
              ),
              _MenuGridTile(
                icon: provider.hideBalance
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
                label: provider.hideBalance
                    ? 'Mostrar\nsaldos'
                    : 'Ocultar\nsaldos',
                onTap: provider.toggleHideBalance,
              ),
              _MenuGridTile(
                icon: Icons.logout_rounded,
                label: 'Cerrar\nsesión',
                onTap: () => _confirmLogout(context),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ProfileInfoCard extends StatelessWidget {
  const _ProfileInfoCard({
    required this.topWidget,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final Widget topWidget;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: KaudalColors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: KaudalColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            topWidget,
            const SizedBox(height: 14),
            Text(
              title,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: KaudalColors.navy,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: const TextStyle(
                fontSize: 12,
                color: KaudalColors.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MenuGridTile extends StatelessWidget {
  const _MenuGridTile({
    required this.icon,
    required this.label,
    required this.onTap,
    this.badgeColor,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color? badgeColor;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: SizedBox(
        width: 78,
        child: Column(
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    color: KaudalColors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: KaudalColors.border),
                  ),
                  child: Icon(icon, color: KaudalColors.navy, size: 24),
                ),
                if (badgeColor != null)
                  Positioned(
                    right: -2,
                    top: -2,
                    child: Container(
                      width: 14,
                      height: 14,
                      decoration: BoxDecoration(
                        color: badgeColor,
                        shape: BoxShape.circle,
                        border: Border.all(color: KaudalColors.white, width: 2),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: KaudalColors.navy,
                height: 1.2,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
