import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sunplus/features/auth/presentation/auth_providers.dart';

/// Si el usuario es invitado, abre el login explicando [reason].
/// Devuelve true si al volver hay sesión.
Future<bool> ensureSignedIn(BuildContext context, WidgetRef ref, {required String reason}) async {
  final auth = ref.read(authRepositoryProvider);
  if (auth.currentUser != null) return true;

  await context.push(Uri(path: '/login', queryParameters: {'reason': reason}).toString());
  return auth.currentUser != null;
}
