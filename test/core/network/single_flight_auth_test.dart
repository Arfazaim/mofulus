import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mofulus/core/network/single_flight_auth_interceptor.dart';
import 'package:mofulus/core/storage/secure_token_storage.dart';

class _InMemoryTokenStorage implements TokenStorage {
  _InMemoryTokenStorage({this.accessToken, this.refreshToken});

  String? accessToken;
  String? refreshToken;

  @override
  Future<void> clear() async {
    accessToken = null;
    refreshToken = null;
  }

  @override
  Future<String?> readAccessToken() async => accessToken;

  @override
  Future<String?> readRefreshToken() async => refreshToken;

  @override
  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    this.accessToken = accessToken;
    this.refreshToken = refreshToken;
  }
}

class _FakeHttpAdapter implements HttpClientAdapter {
  _FakeHttpAdapter(this.handler);

  final Future<ResponseBody> Function(RequestOptions options) handler;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) {
    return handler(options);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody _jsonBody(Map<String, dynamic> body, int statusCode) {
  return ResponseBody.fromString(
    jsonEncode(body),
    statusCode,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );
}

void main() {
  test('5 parallel 401 requests trigger exactly 1 refresh call and all succeed',
      () async {
    final storage = _InMemoryTokenStorage(
      accessToken: 'expired-access',
      refreshToken: 'refresh-1',
    );
    var refreshCount = 0;
    var sessionExpiredCalls = 0;

    final adapter = _FakeHttpAdapter((options) async {
      if (options.path == '/auth/refresh') {
        refreshCount++;
        await Future<void>.delayed(const Duration(milliseconds: 20));
        return _jsonBody({
          'data': {
            'access_token': 'fresh-access',
            'refresh_token': 'refresh-2',
            'expires_in': 900,
          },
        }, 200);
      }

      if (options.headers['Authorization'] == 'Bearer fresh-access') {
        return _jsonBody({'data': {'ok': true, 'path': options.path}}, 200);
      }

      return _jsonBody({
        'error': {
          'code': 'UNAUTHENTICATED',
          'message': 'Token expired',
        },
      }, 401);
    });

    final baseOptions = BaseOptions(baseUrl: 'https://api.test/api/v1');
    final authDio = Dio(baseOptions)..httpClientAdapter = adapter;
    final apiDio = Dio(baseOptions)..httpClientAdapter = adapter;

    apiDio.interceptors.add(
      SingleFlightAuthInterceptor(
        tokenStorage: storage,
        retryDio: authDio,
        onRefreshToken: (refreshToken) async {
          final res = await authDio.post<Map<String, dynamic>>(
            '/auth/refresh',
            data: {'refresh_token': refreshToken},
          );
          final data = res.data!['data'] as Map<String, dynamic>;
          return (
            accessToken: data['access_token'] as String,
            refreshToken: data['refresh_token'] as String,
          );
        },
        onSessionExpired: () => sessionExpiredCalls++,
      ),
    );

    final responses = await Future.wait(
      List.generate(
        5,
        (i) => apiDio.get<Map<String, dynamic>>('/accounts/$i'),
      ),
    );

    expect(refreshCount, 1);
    expect(sessionExpiredCalls, 0);
    expect(await storage.readAccessToken(), 'fresh-access');
    expect(await storage.readRefreshToken(), 'refresh-2');
    for (final res in responses) {
      expect(res.statusCode, 200);
      expect((res.data!['data'] as Map<String, dynamic>)['ok'], isTrue);
    }
  });

  test('failed refresh clears tokens and notifies session expiration once',
      () async {
    final storage = _InMemoryTokenStorage(
      accessToken: 'expired-access',
      refreshToken: 'revoked-refresh',
    );
    var refreshCount = 0;
    var sessionExpiredCalls = 0;

    final adapter = _FakeHttpAdapter((options) async {
      if (options.path == '/auth/refresh') {
        refreshCount++;
        return _jsonBody({
          'error': {
            'code': 'UNAUTHENTICATED',
            'message': 'Refresh token revoked',
          },
        }, 401);
      }
      return _jsonBody({
        'error': {
          'code': 'UNAUTHENTICATED',
          'message': 'Token expired',
        },
      }, 401);
    });

    final baseOptions = BaseOptions(baseUrl: 'https://api.test/api/v1');
    final authDio = Dio(baseOptions)..httpClientAdapter = adapter;
    final apiDio = Dio(baseOptions)..httpClientAdapter = adapter;

    apiDio.interceptors.add(
      SingleFlightAuthInterceptor(
        tokenStorage: storage,
        retryDio: authDio,
        onRefreshToken: (refreshToken) async {
          await authDio.post<Map<String, dynamic>>(
            '/auth/refresh',
            data: {'refresh_token': refreshToken},
          );
          return null;
        },
        onSessionExpired: () => sessionExpiredCalls++,
      ),
    );

    final results = await Future.wait(
      List.generate(
        3,
        (i) => apiDio
            .get<Map<String, dynamic>>('/accounts/$i')
            .then<int?>((r) => r.statusCode)
            .catchError((Object e) => (e as DioException).response?.statusCode),
      ),
    );

    expect(refreshCount, 1);
    expect(sessionExpiredCalls, 1);
    expect(await storage.readAccessToken(), isNull);
    expect(await storage.readRefreshToken(), isNull);
    expect(results, everyElement(401));
  });
}
