import 'package:flutter/foundation.dart';
import 'package:sunplus/core/network/api_exception.dart';

@immutable
class AppUser {
  const AppUser({required this.id, required this.email, this.displayName});

  final String id;
  final String email;
  final String? displayName;

  /// Nombre para mostrar: el del registro o lo que va antes de la @.
  String get shortName {
    final name = displayName?.trim() ?? '';
    if (name.isNotEmpty) return name;
    return email.split('@').first;
  }

  @override
  bool operator ==(Object other) =>
      other is AppUser && other.id == id && other.email == email && other.displayName == displayName;

  @override
  int get hashCode => Object.hash(id, email, displayName);
}

/// Error de autenticación con mensaje para mostrar al usuario.
class AuthException implements Exception, UserFacingError {
  const AuthException(this.message);
  @override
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
/// Con Supabase configurado: `SupabaseAuthRepository`. Sin llaves (tests,
/// builds sin variables): `PendingAuthRepository`, que solo permite invitado.
abstract interface class AuthRepository {
  AppUser? get currentUser;

  Stream<AppUser?> authStateChanges();

  Future<AppUser> signInWithEmail({required String email, required String password});

  Future<AppUser> signUpWithEmail({required String name, required String email, required String password});

  Future<void> sendPasswordReset(String email);

  Future<void> signOut();
}
