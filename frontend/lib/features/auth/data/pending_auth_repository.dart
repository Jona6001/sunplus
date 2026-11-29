import 'package:sunplus/features/auth/domain/auth_repository.dart';

/// Implementación provisional: la app funciona como invitado y cualquier
/// intento de login/registro avisa que falta conectar Supabase.
class PendingAuthRepository implements AuthRepository {
  const PendingAuthRepository();

  @override
  AppUser? get currentUser => null;

  @override
  Stream<AppUser?> authStateChanges() => Stream.value(null);

  @override
  Future<AppUser> signInWithEmail({required String email, required String password}) =>
      Future.error(const AuthNotConfiguredException());

  @override
  Future<AppUser> signUpWithEmail({required String name, required String email, required String password}) =>
      Future.error(const AuthNotConfiguredException());

  @override
  Future<void> sendPasswordReset(String email) => Future.error(const AuthNotConfiguredException());

  @override
  Future<void> signOut() async {}
}
