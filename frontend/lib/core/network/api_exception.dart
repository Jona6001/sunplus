import 'package:dio/dio.dart';

/// Error de la API con un mensaje listo para mostrar al usuario.
class ApiException implements Exception {
  const ApiException(this.message, {this.statusCode, this.isNetworkError = false});

  factory ApiException.fromDio(DioException error) {
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.transformTimeout:
      case DioExceptionType.connectionError:
        return const ApiException(
          'No se pudo conectar con el servidor. Revisa tu conexión o que el backend esté encendido.',
          isNetworkError: true,
        );
      case DioExceptionType.badResponse:
        final status = error.response?.statusCode;
        return ApiException(
          _serverMessage(error.response?.data) ?? 'El servidor respondió con un error ($status).',
          statusCode: status,
        );
      case DioExceptionType.cancel:
        return const ApiException('La petición se canceló.');
      case DioExceptionType.badCertificate:
      case DioExceptionType.unknown:
        return ApiException(
          'Error inesperado de red: ${error.message ?? error.type.name}',
          isNetworkError: true,
        );
    }
  }

  final String message;
  final int? statusCode;
  final bool isNetworkError;

  /// Fallos transitorios que vale la pena reintentar. El 503 del backend
  /// significa "TMDB no configurado", así que no se reintenta.
  bool get isRetryable {
    final status = statusCode;
    return isNetworkError || (status != null && status >= 500 && status != 503);
  }

  /// El backend responde `{ "error": { "status": 503, "message": "..." } }`.
  static String? _serverMessage(Object? data) {
    if (data is Map && data['error'] is Map) {
      final message = (data['error'] as Map)['message'];
      if (message is String && message.isNotEmpty) return message;
    }
    return null;
  }

  @override
  String toString() => message;
}

/// Error cuyo [message] ya está escrito para el usuario (login, base de
/// datos, compras...). [describeError] lo muestra tal cual.
abstract interface class UserFacingError {
  String get message;
}

/// Mensaje legible para cualquier error que llegue a la UI.
String describeError(Object error) {
  if (error is ApiException) return error.message;
  if (error is UserFacingError) return error.message;
  return 'Algo salió mal. Intenta de nuevo.';
}
