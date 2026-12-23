import 'dart:async';

import 'package:dio/dio.dart';

import '../storage/secure_token_storage.dart';

typedef RefreshTokenCallback = Future<({String accessToken, String refreshToken})?>
    Function(String refreshToken);

/// Ensures concurrent 401 responses trigger at most ONE `/auth/refresh` call
/// so strict refresh-token family rotation does not revoke the user's session.
class SingleFlightAuthInterceptor extends Interceptor {
  SingleFlightAuthInterceptor({
    required this._tokenStorage,
    required this._retryDio,
    required this._onRefreshToken,
    required this._onSessionExpired,
  });

  final TokenStorage _tokenStorage;
  final Dio _retryDio;
  final RefreshTokenCallback _onRefreshToken;
  final void Function() _onSessionExpired;

  Future<String?>? _inFlightRefresh;

  static const _usedAccessTokenKey = '_usedAccessToken';
  static const _retriedKey = '_retriedAfterRefresh';
  static const formDataBuilderExtraKey = 'formDataBuilder';

  static bool _isPublicAuthPath(String path) {
    return path.endsWith('/auth/login') ||
        path.endsWith('/auth/register') ||
        path.endsWith('/auth/refresh');
  }

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    if (!_isPublicAuthPath(options.path) &&
        !options.headers.containsKey('Authorization')) {
      final token = await _tokenStorage.readAccessToken();
      if (token != null && token.isNotEmpty) {
        options.headers['Authorization'] = 'Bearer $token';
        options.extra[_usedAccessTokenKey] = token;
      }
    }
    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final status = err.response?.statusCode;
    final options = err.requestOptions;

    if (status != 401 ||
        _isPublicAuthPath(options.path) ||
        options.extra[_retriedKey] == true) {
      handler.next(err);
      return;
    }

    final failedToken = options.extra[_usedAccessTokenKey] as String?;
    final newAccessToken = await _refreshSingleFlight(failedToken);
    if (newAccessToken == null || newAccessToken.isEmpty) {
      handler.next(err);
      return;
    }

    try {
      final retryOptions = options.copyWith(
        headers: {
          ...options.headers,
          'Authorization': 'Bearer $newAccessToken',
        },
        extra: {
          ...options.extra,
          _retriedKey: true,
          _usedAccessTokenKey: newAccessToken,
        },
      );

      final builder = options.extra[formDataBuilderExtraKey];
      if (builder is FormData Function()) {
        retryOptions.data = builder();
      }

      final response = await _retryDio.fetch<dynamic>(retryOptions);
      handler.resolve(response);
    } on DioException catch (retryErr) {
      handler.next(retryErr);
    }
  }

  Future<String?> _refreshSingleFlight(String? failedWithToken) {
    final existing = _inFlightRefresh;
    if (existing != null) return existing;

    final future = _executeRefresh(failedWithToken);
    _inFlightRefresh = future;
    future.whenComplete(() {
      if (identical(_inFlightRefresh, future)) {
        _inFlightRefresh = null;
      }
    });
    return future;
  }

  Future<String?> _executeRefresh(String? failedWithToken) async {
    final currentAccess = await _tokenStorage.readAccessToken();
    if (currentAccess != null &&
        currentAccess.isNotEmpty &&
        currentAccess != failedWithToken) {
      return currentAccess;
    }

    final refreshToken = await _tokenStorage.readRefreshToken();
    if (refreshToken == null || refreshToken.isEmpty) {
      await _tokenStorage.clear();
      _onSessionExpired();
      return null;
    }

    try {
      final rotated = await _onRefreshToken(refreshToken);
      if (rotated == null) {
        await _tokenStorage.clear();
        _onSessionExpired();
        return null;
      }
      await _tokenStorage.saveTokens(
        accessToken: rotated.accessToken,
        refreshToken: rotated.refreshToken,
      );
      return rotated.accessToken;
    } catch (_) {
      await _tokenStorage.clear();
      _onSessionExpired();
      return null;
    }
  }
}
