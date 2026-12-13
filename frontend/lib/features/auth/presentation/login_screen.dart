import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sunplus/features/auth/domain/auth_repository.dart';
import 'package:sunplus/features/auth/presentation/auth_providers.dart';
import 'package:sunplus/features/auth/presentation/validators.dart';
import 'package:sunplus/features/auth/presentation/widgets/auth_layout.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key, this.reason});

  /// Por qué se pide iniciar sesión (ej. "Inicia sesión para comprar boletos").
  final String? reason;

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _loading = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() => _loading = true);
    try {
      await ref.read(authRepositoryProvider).signInWithEmail(email: _email.text.trim(), password: _password.text);
      if (mounted) context.pop();
    } on AuthException catch (e) {
      if (mounted) _showMessage(e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _forgotPassword() async {
    final emailError = AuthValidators.email(_email.text);
    if (emailError != null) {
      _showMessage('Escribe tu correo para recuperar la contraseña');
      return;
    }
    try {
      await ref.read(authRepositoryProvider).sendPasswordReset(_email.text.trim());
      if (mounted) _showMessage('Te enviamos un correo para restablecer tu contraseña');
    } on AuthException catch (e) {
      if (mounted) _showMessage(e.message);
    }
  }

  /// El registro se apila sobre el login: si termina con sesión, el login
  /// también se cierra y quien lo abrió (ej. una compra) puede continuar.
  Future<void> _openRegister() async {
    await context.push('/register?from=login');
    if (mounted && ref.read(authRepositoryProvider).currentUser != null) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    return AuthLayout(
      title: 'Inicia sesión',
      subtitle: widget.reason ?? 'Sincroniza tu historial, reseñas y boletos en todos tus dispositivos',
      children: [
        Form(
          key: _formKey,
          child: AutofillGroup(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.email],
                  validator: AuthValidators.email,
                  decoration: const InputDecoration(
                    labelText: 'Correo electrónico',
                    prefixIcon: Icon(Icons.mail_outline_rounded),
                  ),
                ),
                const SizedBox(height: 14),
                PasswordField(
                  controller: _password,
                  label: 'Contraseña',
                  validator: AuthValidators.password,
                  textInputAction: TextInputAction.done,
                  autofillHints: const [AutofillHints.password],
                  onSubmitted: (_) => _submit(),
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(onPressed: _forgotPassword, child: const Text('¿Olvidaste tu contraseña?')),
                ),
                const SizedBox(height: 8),
                FilledButton(
                  onPressed: _loading ? null : _submit,
                  child: _loading
                      ? const SizedBox.square(dimension: 22, child: CircularProgressIndicator(strokeWidth: 2.5))
                      : const Text('Iniciar sesión'),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            const Text('¿No tienes cuenta?'),
            TextButton(
              onPressed: _openRegister,
              child: const Text('Crear cuenta'),
            ),
          ],
        ),
        TextButton(onPressed: () => context.pop(), child: const Text('Seguir como invitado')),
      ],
    );
  }
}
