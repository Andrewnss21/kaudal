import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/kaudal_colors.dart';
import '../../../core/utils/validators.dart';
import '../../providers/finance_provider.dart';
import '../../widgets/kaudal_logo.dart';

/// Flujo de acceso limpio estilo Magpie manteniendo el flujo Rial / Kaudal:
/// Abre primero en Registro con su botón principal, y debajo ofrece
/// "¿Ya tienes cuenta? Inicia sesión" para cambiar al modo de acceso.
class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  bool _isRegisterMode = true;
  bool _obscurePassword = true;
  bool _obscureConfirm = true;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _toggleMode() {
    context.read<FinanceProvider>().clearError();
    setState(() {
      _isRegisterMode = !_isRegisterMode;
    });
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final provider = context.read<FinanceProvider>();
    if (_isRegisterMode) {
      await provider.register(
        fullName: _nameController.text.trim(),
        email: _emailController.text.trim(),
        password: _passwordController.text,
      );
    } else {
      await provider.login(
        email: _emailController.text.trim(),
        password: _passwordController.text,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<FinanceProvider>();

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
          padding: const EdgeInsets.fromLTRB(24, 34, 24, 28),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 8),
                const Center(
                  child: KaudalLogo(size: 56, showWordmark: false),
                ),
                const SizedBox(height: 20),
                Text(
                  _isRegisterMode ? 'Crear cuenta' : 'Bienvenido de vuelta',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: context.kdTextPrimary,
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.7,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  _isRegisterMode
                      ? 'USD, Bolívares y USDT 100% offline en tu dispositivo.'
                      : 'Inicia sesión con tu cuenta local de Kaudal.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: context.kdTextSecondary,
                    fontSize: 13.5,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 28),
                if (provider.errorMessage != null) ...[
                  Container(
                    padding: const EdgeInsets.all(13),
                    decoration: BoxDecoration(
                      color: context.kdRoseSoft,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.error_outline_rounded,
                          color: KaudalColors.rose,
                          size: 20,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            provider.errorMessage!,
                            style: const TextStyle(
                              color: KaudalColors.rose,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                if (_isRegisterMode) ...[
                  TextFormField(
                    controller: _nameController,
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.next,
                    validator: KaudalValidators.fullName,
                    decoration: const InputDecoration(
                      labelText: 'Nombre completo',
                      hintText: 'Ej. Andrés Silva',
                      prefixIcon: Icon(Icons.person_outline_rounded),
                    ),
                  ),
                  const SizedBox(height: 14),
                ],
                TextFormField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  autocorrect: false,
                  textInputAction: TextInputAction.next,
                  validator: KaudalValidators.email,
                  decoration: const InputDecoration(
                    labelText: 'Correo electrónico',
                    hintText: 'tu@correo.com',
                    prefixIcon: Icon(Icons.alternate_email_rounded),
                  ),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _passwordController,
                  obscureText: _obscurePassword,
                  textInputAction: _isRegisterMode
                      ? TextInputAction.next
                      : TextInputAction.done,
                  onFieldSubmitted: (_) {
                    if (!_isRegisterMode) _submit();
                  },
                  validator: (val) => KaudalValidators.password(
                    val,
                    isRegister: _isRegisterMode,
                  ),
                  decoration: InputDecoration(
                    labelText: 'Contraseña',
                    hintText: _isRegisterMode
                        ? 'Mínimo 6 caracteres'
                        : 'Tu contraseña',
                    prefixIcon: const Icon(Icons.lock_outline_rounded),
                    suffixIcon: IconButton(
                      onPressed: () =>
                          setState(() => _obscurePassword = !_obscurePassword),
                      icon: Icon(
                        _obscurePassword
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                      ),
                    ),
                  ),
                ),
                if (_isRegisterMode) ...[
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _confirmPasswordController,
                    obscureText: _obscureConfirm,
                    textInputAction: TextInputAction.done,
                    onFieldSubmitted: (_) => _submit(),
                    validator: (val) {
                      if (val == null || val.isEmpty) {
                        return 'Confirma tu contraseña.';
                      }
                      if (val != _passwordController.text) {
                        return 'Las contraseñas no coinciden.';
                      }
                      return null;
                    },
                    decoration: InputDecoration(
                      labelText: 'Confirmar contraseña',
                      hintText: 'Repite tu contraseña',
                      prefixIcon: const Icon(Icons.verified_user_outlined),
                      suffixIcon: IconButton(
                        onPressed: () =>
                            setState(() => _obscureConfirm = !_obscureConfirm),
                        icon: Icon(
                          _obscureConfirm
                              ? Icons.visibility_off_outlined
                              : Icons.visibility_outlined,
                        ),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: provider.isLoading ? null : _submit,
                  child: provider.isLoading
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.4,
                            color: KaudalColors.white,
                          ),
                        )
                      : Text(
                          _isRegisterMode ? 'Crear cuenta' : 'Iniciar sesión',
                        ),
                ),
                const SizedBox(height: 18),
                Center(
                  child: TextButton(
                    onPressed: provider.isLoading ? null : _toggleMode,
                    child: RichText(
                      text: TextSpan(
                        style: TextStyle(
                          color: context.kdTextSecondary,
                          fontSize: 14,
                        ),
                        children: _isRegisterMode
                            ? const [
                                TextSpan(text: '¿Ya tienes cuenta? '),
                                TextSpan(
                                  text: 'Inicia sesión',
                                  style: TextStyle(
                                    color: KaudalColors.electricBlue,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ]
                            : const [
                                TextSpan(text: '¿Nuevo en Kaudal? '),
                                TextSpan(
                                  text: 'Crear cuenta',
                                  style: TextStyle(
                                    color: KaudalColors.electricBlue,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.shield_outlined,
                      size: 15,
                      color: KaudalColors.emerald,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Cifrado local SHA-256 · 100% offline SQLite',
                      style: TextStyle(
                        color: context.kdTextMuted,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
