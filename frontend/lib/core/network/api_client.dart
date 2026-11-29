import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sunplus/core/config/env.dart';
import 'package:sunplus/core/network/api_exception.dart';

final dioProvider = Provider<Dio>((ref) {
  // Con "/" final, Dio concatena "movies/popular" → ".../api/movies/popular".
  final baseUrl = Env.apiBaseUrl.endsWith('/') ? Env.apiBaseUrl : '${Env.apiBaseUrl}/';
  final dio = Dio(
    BaseOptions(
      baseUrl: baseUrl,
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 20),
      responseType: ResponseType.json,
    ),
  );
  if (kDebugMode) {
    dio.interceptors.add(
      LogInterceptor(requestHeader: false, responseHeader: false, logPrint: (o) => debugPrint('$o')),
    );
  }
  ref.onDispose(dio.close);
  return dio;
});

final apiClientProvider = Provider<ApiClient>((ref) => ApiClient(ref.watch(dioProvider)));

/// Cliente HTTP del backend de SunPlus. Convierte errores de Dio en [ApiException].
class ApiClient {
  ApiClient(this._dio);

  final Dio _dio;

  /// GET que devuelve un objeto JSON. [path] va sin "/" inicial (ej. `movies/popular`).
  Future<Map<String, dynamic>> getJson(String path, {Map<String, dynamic>? query}) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(path, queryParameters: query);
      return response.data ?? const {};
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }
}
