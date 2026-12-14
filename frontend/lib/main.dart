import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sunplus/app.dart';
import 'package:sunplus/core/network/api_exception.dart';
import 'package:sunplus/core/storage/shared_prefs_provider.dart';
import 'package:sunplus/core/supabase/supabase_setup.dart';

Future<void> main() async {
  // Las builds de release solo incluyen los íconos de Lucide que se usan.
  LucideIcons.forceCompileTimeTreeShaking();
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  await initializeDateFormatting('es');
  await SupabaseSetup.initialize();
  final prefs = await SharedPreferences.getInstance();

  runApp(
    ProviderScope(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      retry: retryTransientErrors,
      child: const SunPlusApp(),
    ),
  );
}

/// Política de reintentos de Riverpod: solo fallos de red/servidor
/// transitorios, hasta 2 veces. Errores como "TMDB no configurado" (503)
/// o 404 se muestran de inmediato.
Duration? retryTransientErrors(int retryCount, Object error) {
  if (retryCount >= 2) return null;
  if (error is ApiException && error.isRetryable) {
    return Duration(milliseconds: 600 * (retryCount + 1));
  }
  return null;
}
