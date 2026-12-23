import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/network/dio_provider.dart';
import 'auth_models.dart';

class AuthRepository {
  const AuthRepository(this._dio);

  final Dio _dio;

  Future<AuthResult> login({
    required String email,
    required String password,
  }) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/auth/login',
        data: {
          'email': email.trim(),
          'password': password,
        },
      );
      return AuthResult.fromJson(
        response.data!['data'] as Map<String, dynamic>,
      );
    } on DioException catch (err) {
      throw ApiException.fromDio(err);
    }
  }

  Future<AuthResult> register({
    required String name,
    required String email,
    required String password,
  }) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/auth/register',
        data: {
          'name': name.trim(),
          'email': email.trim(),
          'password': password,
        },
      );
      return AuthResult.fromJson(
        response.data!['data'] as Map<String, dynamic>,
      );
    } on DioException catch (err) {
      throw ApiException.fromDio(err);
    }
  }

  Future<UserModel> fetchMe() async {
    try {
      final response = await _dio.get<Map<String, dynamic>>('/me');
      return UserModel.fromJson(
        response.data!['data'] as Map<String, dynamic>,
      );
    } on DioException catch (err) {
      throw ApiException.fromDio(err);
    }
  }

  Future<UserModel> updateMe({required String name}) async {
    try {
      final response = await _dio.patch<Map<String, dynamic>>(
        '/me',
        data: {'name': name.trim()},
      );
      return UserModel.fromJson(
        response.data!['data'] as Map<String, dynamic>,
      );
    } on DioException catch (err) {
      throw ApiException.fromDio(err);
    }
  }

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    try {
      await _dio.post<Map<String, dynamic>>(
        '/me/password',
        data: {
          'current_password': currentPassword,
          'new_password': newPassword,
        },
      );
    } on DioException catch (err) {
      throw ApiException.fromDio(err);
    }
  }

  Future<void> deleteAccount() async {
    try {
      await _dio.delete<Map<String, dynamic>>('/me');
    } on DioException catch (err) {
      throw ApiException.fromDio(err);
    }
  }

  Future<void> logout({String? refreshToken}) async {
    try {
      await _dio.post<Map<String, dynamic>>(
        '/auth/logout',
        data: refreshToken == null ? const <String, dynamic>{} : {'refresh_token': refreshToken},
      );
    } on DioException catch (err) {
      throw ApiException.fromDio(err);
    }
  }
}

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(ref.watch(apiDioProvider));
});
