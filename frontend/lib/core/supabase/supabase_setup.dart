import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:sunplus/core/config/env.dart';
import 'package:sunplus/core/network/api_exception.dart';

/// Inicializa Supabase una sola vez, en `main()`.
///
/// Si la app se compiló sin `SUPABASE_URL` / `SUPABASE_ANON_KEY` (tests,
/// builds sin variables) no se inicializa y todo funciona como invitado:
/// historial local, sin login, sin compras ni reseñas propias.
abstract final class SupabaseSetup {
  static bool _ready = false;

  static bool get isReady => _ready;

  static Future<void> initialize() async {
    if (!Env.isSupabaseConfigured) return;
    try {
      await Supabase.initialize(url: Env.supabaseUrl, publishableKey: Env.supabaseAnonKey);
      _ready = true;
    } catch (error) {
      debugPrint('No se pudo inicializar Supabase: $error');
    }
  }
}

/// Cliente de Supabase, o null si no está configurado.
final supabaseClientProvider = Provider<SupabaseClient?>(
  (ref) => SupabaseSetup.isReady ? Supabase.instance.client : null,
);

/// Error de la base de datos con un mensaje listo para mostrar.
class DataException implements UserFacingError {
  const DataException(this.message, {this.code, this.isNetworkError = false});

  @override
  final String message;

  /// Código de Postgres/PostgREST o el texto de `raise exception` (ej. SEATS_TAKEN).
  final String? code;
  final bool isNetworkError;

  @override
  String toString() => message;
}

/// Convierte errores de Supabase (PostgREST, red) en [DataException].
DataException toDataException(Object error, {String fallback = 'No se pudo completar la operación.'}) {
  if (error is DataException) return error;
  if (error is PostgrestException) {
    // `raise exception 'SEATS_TAKEN'` llega con ese texto como mensaje.
    return DataException(fallback, code: error.message.isNotEmpty ? error.message : error.code);
  }
  if (error is AuthException) {
    return const DataException('Tu sesión expiró. Vuelve a iniciar sesión.', code: 'AUTH');
  }
  if (error is TimeoutException || error.runtimeType.toString().contains('ClientException') ||
      error.runtimeType.toString().contains('SocketException')) {
    return const DataException(
      'No se pudo conectar con la base de datos. Revisa tu conexión.',
      isNetworkError: true,
    );
  }
  return DataException(fallback);
}

/// Ejecuta [action] y traduce cualquier error de Supabase a [DataException].
Future<T> guardSupabase<T>(Future<T> Function() action, {String fallback = 'No se pudo completar la operación.'}) async {
  try {
    return await action();
  } catch (error) {
    throw toDataException(error, fallback: fallback);
  }
}
