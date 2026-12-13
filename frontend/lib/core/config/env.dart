import 'package:flutter/foundation.dart';

/// Variables de `frontend/.env`, inyectadas al compilar con
/// `flutter run --dart-define-from-file=.env` (ya configurado en
/// `.vscode/launch.json`).
///
/// Todo lo que está aquí termina dentro de la app: SOLO valores públicos.
/// Los secretos (como el token de TMDB) viven en el backend.
abstract final class Env {
  static const String _apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://localhost:3000/api',
  );

  /// URL base del backend, terminada en `/api`.
  ///
  /// Con `localhost` en el .env funciona tal cual en el navegador. En el
  /// emulador de Android, "localhost" es el propio emulador y tu PC es
  /// `10.0.2.2`, así que se traduce automáticamente.
  static String get apiBaseUrl => resolveApiBaseUrl(
    _apiBaseUrl,
    isAndroidEmulatorLike: !kIsWeb && defaultTargetPlatform == TargetPlatform.android,
  );

  /// Supabase: login, historial en la nube, reseñas y compras.
  /// `SUPABASE_ANON_KEY` es la llave **publicable** (`sb_publishable_…`).
  static const String supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const String supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

  static bool get isSupabaseConfigured => supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;
}

final _localhost = RegExp(r'^(https?://)(localhost|127\.0\.0\.1)(?=[:/]|$)');

@visibleForTesting
String resolveApiBaseUrl(String url, {required bool isAndroidEmulatorLike}) =>
    isAndroidEmulatorLike ? url.replaceFirstMapped(_localhost, (m) => '${m[1]}10.0.2.2') : url;
