import 'package:decimal/decimal.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/money/money.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/network/dio_provider.dart';
import '../../../core/time/time_format.dart';
import 'account_models.dart';

class AccountRepository {
  const AccountRepository(this._dio);

  final Dio _dio;

  Future<List<AccountModel>> listAccounts({bool includeArchived = false}) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/accounts',
        queryParameters: {'include_archived': includeArchived},
      );
      final items = response.data!['data'] as List<dynamic>;
      return items
          .whereType<Map<String, dynamic>>()
          .map(AccountModel.fromJson)
          .toList(growable: false);
    } on DioException catch (err) {
      throw ApiException.fromDio(err);
    }
  }

  Future<AccountModel> createAccount({
    required String name,
    required AccountType type,
    required Decimal openingBalance,
    String currency = 'IDR',
  }) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/accounts',
        data: {
          'name': name.trim(),
          'type': type.apiValue,
          'currency': currency,
          'opening_balance': Money.toApiString(openingBalance),
        },
      );
      return AccountModel.fromJson(
        response.data!['data'] as Map<String, dynamic>,
      );
    } on DioException catch (err) {
      throw ApiException.fromDio(err);
    }
  }

  Future<AccountModel> updateAccount(
    String id, {
    String? name,
    AccountType? type,
    bool? isArchived,
  }) async {
    try {
      final payload = <String, dynamic>{
        if (name != null) 'name': name.trim(),
        if (type != null) 'type': type.apiValue,
        'is_archived': ?isArchived,
      };
      final response = await _dio.patch<Map<String, dynamic>>(
        '/accounts/$id',
        data: payload,
      );
      return AccountModel.fromJson(
        response.data!['data'] as Map<String, dynamic>,
      );
    } on DioException catch (err) {
      throw ApiException.fromDio(err);
    }
  }

  Future<AccountModel> archiveAccount(String id) async {
    try {
      final response = await _dio.delete<Map<String, dynamic>>('/accounts/$id');
      return AccountModel.fromJson(
        response.data!['data'] as Map<String, dynamic>,
      );
    } on DioException catch (err) {
      throw ApiException.fromDio(err);
    }
  }

  Future<void> adjustBalance(
    String id, {
    required Decimal actualBalance,
    required String idempotencyKey,
    String? categoryId,
    DateTime? occurredAt,
    String? note,
  }) async {
    try {
      final trimmedNote = note?.trim();
      await _dio.post<Map<String, dynamic>>(
        '/accounts/$id/adjust-balance',
        options: Options(headers: {'Idempotency-Key': idempotencyKey}),
        data: {
          'actual_balance': Money.toApiString(actualBalance),
          'category_id': ?categoryId,
          if (occurredAt != null) 'occurred_at': TimeFormat.toApiUtc(occurredAt),
          if (trimmedNote != null && trimmedNote.isNotEmpty) 'note': trimmedNote,
        },
      );
    } on DioException catch (err) {
      throw ApiException.fromDio(err);
    }
  }
}

final accountRepositoryProvider = Provider<AccountRepository>((ref) {
  return AccountRepository(ref.watch(apiDioProvider));
});
