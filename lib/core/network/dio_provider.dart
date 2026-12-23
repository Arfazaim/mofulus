import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/app_config.dart';
import '../storage/secure_token_storage.dart';
import 'single_flight_auth_interceptor.dart';

final sessionExpiredControllerProvider =
    Provider<StreamController<void>>((ref) {
  final controller = StreamController<void>.broadcast();
  ref.onDispose(controller.close);
  return controller;
});

BaseOptions _baseDioOptions() {
  return BaseOptions(
    baseUrl: AppConfig.apiV1BaseUrl,
    connectTimeout: const Duration(seconds: 15),
    receiveTimeout: const Duration(seconds: 30),
    sendTimeout: const Duration(seconds: 30),
    headers: const {
      'Accept': 'application/json',
    },
  );
}

/// Bare Dio client without auth interceptor, used for `/auth/refresh` and retries.
final authDioProvider = Provider<Dio>((ref) {
  return Dio(_baseDioOptions());
});

final apiDioProvider = Provider<Dio>((ref) {
  final tokenStorage = ref.watch(tokenStorageProvider);
  final authDio = ref.watch(authDioProvider);
  final expiredController = ref.watch(sessionExpiredControllerProvider);

  final dio = Dio(_baseDioOptions());
  dio.interceptors.add(
    SingleFlightAuthInterceptor(
      tokenStorage: tokenStorage,
      retryDio: authDio,
      onRefreshToken: (refreshToken) async {
        final response = await authDio.post<Map<String, dynamic>>(
          '/auth/refresh',
          data: {'refresh_token': refreshToken},
        );
        final data = response.data?['data'] as Map<String, dynamic>?;
        if (data == null) return null;
        final access = data['access_token'] as String?;
        final refresh = data['refresh_token'] as String?;
        if (access == null || refresh == null) return null;
        return (accessToken: access, refreshToken: refresh);
      },
      onSessionExpired: () {
        if (!expiredController.isClosed) {
          expiredController.add(null);
        }
      },
    ),
  );
  return dio;
});
