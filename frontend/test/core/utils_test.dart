import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:sunplus/core/network/api_exception.dart';
import 'package:sunplus/core/utils/formatters.dart';
import 'package:sunplus/features/auth/presentation/validators.dart';
import 'package:sunplus/main.dart';

void main() {
  setUpAll(() => initializeDateFormatting('es'));

  group('formatters', () {
    test('formatRuntime', () {
      expect(formatRuntime(135), '2 h 15 min');
      expect(formatRuntime(120), '2 h');
      expect(formatRuntime(45), '45 min');
      expect(formatRuntime(null), '');
    });

    test('formatDuration', () {
      expect(formatDuration(const Duration(seconds: 125)), '02:05');
      expect(formatDuration(const Duration(hours: 1, minutes: 2, seconds: 5)), '1:02:05');
      expect(formatDuration(const Duration(seconds: -3)), '00:00');
    });

    test('timeAgo', () {
      final now = DateTime(2026, 11, 26, 12);
      expect(timeAgo(now.subtract(const Duration(seconds: 20)), now: now), 'hace un momento');
      expect(timeAgo(now.subtract(const Duration(minutes: 5)), now: now), 'hace 5 min');
      expect(timeAgo(now.subtract(const Duration(hours: 3)), now: now), 'hace 3 h');
      expect(timeAgo(now.subtract(const Duration(days: 1)), now: now), 'ayer');
      expect(timeAgo(now.subtract(const Duration(days: 4)), now: now), 'hace 4 días');
      expect(timeAgo(DateTime(2026, 1, 5), now: now), '5 de enero de 2026');
    });
  });

  group('AuthValidators', () {
    test('email', () {
      expect(AuthValidators.email(''), isNotNull);
      expect(AuthValidators.email('hola@'), isNotNull);
      expect(AuthValidators.email('hola@uni.edu.mx'), isNull);
    });

    test('password y confirmación', () {
      expect(AuthValidators.password('123'), isNotNull);
      expect(AuthValidators.password('123456'), isNull);
      final confirm = AuthValidators.confirmPassword(() => 'secreto1');
      expect(confirm('secreto2'), isNotNull);
      expect(confirm('secreto1'), isNull);
    });
  });

  group('ApiException', () {
    DioException badResponse(int status, Object? data) => DioException(
      requestOptions: RequestOptions(),
      type: DioExceptionType.badResponse,
      response: Response(requestOptions: RequestOptions(), statusCode: status, data: data),
    );

    test('usa el mensaje del backend', () {
      final e = ApiException.fromDio(
        badResponse(503, {
          'error': {'status': 503, 'message': 'TMDB no está configurado'},
        }),
      );
      expect(e.message, 'TMDB no está configurado');
      expect(e.isRetryable, isFalse, reason: '503 = configuración, no se reintenta');
    });

    test('errores de conexión se reintentan; 404 no', () {
      final offline = ApiException.fromDio(
        DioException(requestOptions: RequestOptions(), type: DioExceptionType.connectionError),
      );
      expect(offline.isNetworkError, isTrue);
      expect(retryTransientErrors(0, offline), isNotNull);
      expect(retryTransientErrors(2, offline), isNull, reason: 'máximo 2 reintentos');
      expect(retryTransientErrors(0, ApiException.fromDio(badResponse(404, null))), isNull);
    });
  });
}
