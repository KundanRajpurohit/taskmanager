import 'package:dio/dio.dart';
import '../storage/secure_storage.dart';
import 'plain_dio.dart';
import 'dio_client.dart';

class AuthInterceptor extends Interceptor {
  bool _isRefreshing = false;
  final List<void Function()> _retryQueue = [];

  @override
  void onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    // 🚫 NEVER touch auth endpoints
    if (options.path.startsWith('/auth')) {
      return handler.next(options);
    }

    final token = await SecureStorage.getAccessToken();
    if (token != null) {
      options.headers['Authorization'] = 'Bearer $token';
    }

    handler.next(options);
  }

  @override
  void onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    // 🚫 Not auth error → pass through
    if (err.response?.statusCode != 401) {
      return handler.next(err);
    }

    // 🚫 Do NOT retry auth endpoints
    if (err.requestOptions.path.startsWith('/auth')) {
      return handler.next(err);
    }

    // 🚫 Already retried once
    if (err.requestOptions.extra['retried'] == true) {
      await _forceLogout();
      return handler.next(err);
    }

    err.requestOptions.extra['retried'] = true;

    if (_isRefreshing) {
      // Queue the request
      _retryQueue.add(() async {
        final retry = await DioClient.dio.fetch(err.requestOptions);
        handler.resolve(retry);
      });
      return;
    }

    _isRefreshing = true;

    try {
      final refreshToken = await SecureStorage.getRefreshToken();
      if (refreshToken == null) throw Exception('No refresh token');

      // 🔥 REFRESH USING PLAIN DIO ONLY
      final response = await plainDio.post(
        '/auth/refresh',
        data: {'refreshToken': refreshToken},
      );

      final newAccessToken = response.data['accessToken'];

      await SecureStorage.saveTokens(
        accessToken: newAccessToken,
        refreshToken: refreshToken,
      );

      // Retry original request
      err.requestOptions.headers['Authorization'] =
          'Bearer $newAccessToken';

      final retryResponse =
          await DioClient.dio.fetch(err.requestOptions);

      // Flush queued requests
      for (final retry in _retryQueue) {
        retry();
      }
      _retryQueue.clear();

      handler.resolve(retryResponse);
    } catch (_) {
      await _forceLogout();
      handler.next(err);
    } finally {
      _isRefreshing = false;
    }
  }

  Future<void> _forceLogout() async {
    await SecureStorage.clear();
  }
}