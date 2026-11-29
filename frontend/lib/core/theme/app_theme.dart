import 'package:material_ui/material_ui.dart';

abstract final class AppColors {
  static const background = Color(0xFF0D0D12);
  static const surface = Color(0xFF17171F);
  static const surfaceHigh = Color(0xFF22222C);
  static const accent = Color(0xFFFFB020); // "Sun"
  static const accentDeep = Color(0xFFFF7A1A);
  static const textPrimary = Color(0xFFF4F1EA);
  static const textMuted = Color(0xFFA09DA8);
  static const danger = Color(0xFFE5484D);
}

abstract final class AppTheme {
  static ThemeData get dark {
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.accent,
      brightness: Brightness.dark,
    ).copyWith(
      primary: AppColors.accent,
      onPrimary: Colors.black,
      secondary: AppColors.accentDeep,
      surface: AppColors.background,
      onSurface: AppColors.textPrimary,
      surfaceContainer: AppColors.surface,
      surfaceContainerHigh: AppColors.surfaceHigh,
      onSurfaceVariant: AppColors.textMuted,
      error: AppColors.danger,
    );

    final rounded = BorderRadius.circular(14);

    return ThemeData(
      colorScheme: scheme,
      scaffoldBackgroundColor: AppColors.background,
      appBarTheme: const AppBarThemeData(
        backgroundColor: AppColors.background,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        centerTitle: false,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.surface,
        indicatorColor: AppColors.accent.withValues(alpha: 0.18),
        labelTextStyle: WidgetStateProperty.all(const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
      ),
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: AppColors.surface,
        border: OutlineInputBorder(borderRadius: rounded, borderSide: BorderSide.none),
        enabledBorder: OutlineInputBorder(borderRadius: rounded, borderSide: BorderSide.none),
        focusedBorder: OutlineInputBorder(
          borderRadius: rounded,
          borderSide: const BorderSide(color: AppColors.accent, width: 1.5),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 48),
          shape: RoundedRectangleBorder(borderRadius: rounded),
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 48),
          foregroundColor: AppColors.textPrimary,
          side: const BorderSide(color: AppColors.surfaceHigh, width: 1.5),
          shape: RoundedRectangleBorder(borderRadius: rounded),
        ),
      ),
      chipTheme: const ChipThemeData(
        backgroundColor: AppColors.surface,
        side: BorderSide.none,
        shape: StadiumBorder(),
      ),
      snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
      dividerTheme: const DividerThemeData(color: AppColors.surfaceHigh),
    );
  }
}
