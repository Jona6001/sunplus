import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sunplus/core/supabase/supabase_setup.dart';
import 'package:sunplus/features/auth/data/pending_auth_repository.dart';
import 'package:sunplus/features/auth/data/supabase_auth_repository.dart';
import 'package:sunplus/features/auth/domain/auth_repository.dart';

/// Supabase si la app se compiló con sus llaves; si no, solo invitado.
final authRepositoryProvider = Provider<AuthRepository>((ref) {
  final client = ref.watch(supabaseClientProvider);
  return client == null ? const PendingAuthRepository() : SupabaseAuthRepository(client);
});

/// Usuario actual (null = invitado).
final authStateProvider = StreamProvider<AppUser?>(
  (ref) => ref.watch(authRepositoryProvider).authStateChanges(),
);

/// Usuario con sesión, o null (invitado o todavía cargando).
final currentUserProvider = Provider<AppUser?>((ref) => ref.watch(authStateProvider).value);

/// Id del usuario con sesión, o null.
final currentUserIdProvider = Provider<String?>((ref) => ref.watch(currentUserProvider)?.id);
