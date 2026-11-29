/// Validadores de formularios de autenticación (devuelven null si es válido).
abstract final class AuthValidators {
  static final _emailPattern = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$');
  static const minPasswordLength = 6;

  static String? email(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Ingresa tu correo';
    if (!_emailPattern.hasMatch(text)) return 'Correo no válido';
    return null;
  }

  static String? password(String? value) {
    final text = value ?? '';
    if (text.isEmpty) return 'Ingresa tu contraseña';
    if (text.length < minPasswordLength) return 'Mínimo $minPasswordLength caracteres';
    return null;
  }

  static String? name(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Ingresa tu nombre';
    if (text.length < 2) return 'Nombre demasiado corto';
    return null;
  }

  static String? Function(String?) confirmPassword(String Function() original) =>
      (value) => value == original() ? null : 'Las contraseñas no coinciden';
}
