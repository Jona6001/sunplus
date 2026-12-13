import 'package:supabase_flutter/supabase_flutter.dart' as sb;
import 'package:sunplus/features/auth/domain/auth_repository.dart';

/// Login con correo y contraseña en Supabase Auth.
///
/// El nombre del registro viaja en `data.display_name`; un trigger de la base
/// de datos (`supabase/schema.sql`) lo copia a la tabla `profiles`.
class SupabaseAuthRepository implements AuthRepository {
  SupabaseAuthRepository(this._client);

  final sb.SupabaseClient _client;

  sb.GoTrueClient get _auth => _client.auth;

  @override
  AppUser? get currentUser => toAppUser(_auth.currentUser);

  @override
  Stream<AppUser?> authStateChanges() async* {
    yield currentUser;
    yield* _auth.onAuthStateChange.map((state) => toAppUser(state.session?.user));
  }

  @override
  Future<AppUser> signInWithEmail({required String email, required String password}) => _guard(() async {
    final response = await _auth.signInWithPassword(email: email, password: password);
    return toAppUser(response.user) ?? (throw const AuthException('No se pudo iniciar sesión. Intenta de nuevo.'));
  });

  @override
  Future<AppUser> signUpWithEmail({required String name, required String email, required String password}) =>
      _guard(() async {
        final response = await _auth.signUp(email: email, password: password, data: {'display_name': name});
        final user = toAppUser(response.user);
        if (user == null) throw const AuthException('No se pudo crear la cuenta. Intenta de nuevo.');
        // Con "Confirm email" activo en Supabase no hay sesión hasta confirmar.
        if (response.session == null) {
          throw const AuthException('Cuenta creada. Te enviamos un correo para confirmarla; después inicia sesión.');
        }
        return user;
      });

  @override
  Future<void> sendPasswordReset(String email) => _guard(() => _auth.resetPasswordForEmail(email));

  @override
  Future<void> signOut() => _guard(_auth.signOut);

  static AppUser? toAppUser(sb.User? user) {
    if (user == null) return null;
    final name = user.userMetadata?['display_name'];
    return AppUser(
      id: user.id,
      email: user.email ?? '',
      displayName: name is String && name.trim().isNotEmpty ? name.trim() : null,
    );
  }

  static Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on AuthException {
      rethrow;
    } on sb.AuthException catch (e) {
      throw AuthException(messageFor(e));
    } catch (_) {
      throw const AuthException('No se pudo conectar. Revisa tu internet e intenta de nuevo.');
    }
  }

  /// Mensajes en español para los códigos de error de Supabase Auth.
  static String messageFor(sb.AuthException e) {
    if (e is sb.AuthRetryableFetchException) {
      return 'No se pudo conectar. Revisa tu internet e intenta de nuevo.';
    }
    return switch (e.code) {
      'invalid_credentials' => 'Correo o contraseña incorrectos.',
      'email_not_confirmed' => 'Primero confirma tu correo (revisa tu bandeja de entrada o spam).',
      'user_already_exists' || 'email_exists' => 'Ya existe una cuenta con ese correo. Inicia sesión.',
      'weak_password' => 'La contraseña es muy débil. Usa al menos 6 caracteres.',
      'email_address_invalid' => 'Ese correo no es válido.',
      'signup_disabled' => 'El registro de cuentas está desactivado.',
      'over_email_send_rate_limit' ||
      'over_request_rate_limit' => 'Demasiados intentos. Espera un momento e intenta de nuevo.',
      _ => 'No se pudo completar: ${e.message}',
    };
  }
}
