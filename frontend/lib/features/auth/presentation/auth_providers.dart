import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sunplus/features/auth/data/pending_auth_repository.dart';
import 'package:sunplus/features/auth/domain/auth_repository.dart';

/// Punto único para cambiar a Supabase:
/// `return SupabaseAuthRepository(Supabase.instance.client);`
final authRepositoryProvider = Provider<AuthRepository>((ref) => const PendingAuthRepository());

/// Usuario actual (null = invitado).
final authStateProvider = StreamProvider<AppUser?>(
  (ref) => ref.watch(authRepositoryProvider).authStateChanges(),
);
