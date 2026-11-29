import 'package:flutter/foundation.dart';

@immutable
class AppUser {
  const AppUser({required this.id, required this.email, this.displayName});

  final String id;
  final String email;
  final String? displayName;
}

/// Error de autenticación con mensaje para mostrar al usuario.
class AuthException implements Exception {
  const AuthException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Se lanza mientras el login no esté conectado a Supabase.
class AuthNotConfiguredException extends AuthException {
  const AuthNotConfiguredException()
    : super('El inicio de sesión estará disponible cuando conectemos la base de datos (Supabase).');
}

/// Contrato de autenticación.
///
/// Hoy: [PendingAuthRepository]. Con Supabase: `SupabaseAuthRepository`
/// usando `supabase.auth` y cambiar `authRepositoryProvider`.
abstract interface class AuthRepository {
  AppUser? get currentUser;

  Stream<AppUser?> authStateChanges();

  Future<AppUser> signInWithEmail({required String email, required String password});

  Future<AppUser> signUpWithEmail({required String name, required String email, required String password});

  Future<void> sendPasswordReset(String email);

  Future<void> signOut();
}
