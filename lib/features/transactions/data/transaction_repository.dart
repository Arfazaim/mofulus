import 'package:decimal/decimal.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/money/money.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/network/dio_provider.dart';
import '../../../core/time/time_format.dart';
import 'transaction_models.dart';

class TransactionRepository {
  const TransactionRepository(this._dio);

  final Dio _dio;

  Future<TransactionPage> listTransactions({
    int limit = 50,
    String? cursor,
    TransactionFilter? filter,
  }) async {
    try {
      final q = filter?.q.trim() ?? '';
      final response = await _dio.get<Map<String, dynamic>>(
        '/transactions',
        queryParameters: {
          'limit': limit,
          if (cursor != null && cursor.isNotEmpty) 'cursor': cursor,
          if (filter?.accountId != null) 'account_id': filter!.accountId,
          if (filter?.categoryId != null) 'category_id': filter!.categoryId,
          if (filter?.type != null) 'type': filter!.type!.apiValue,
          if (filter?.from != null) 'from': TimeFormat.toApiUtc(filter!.from!),
          if (filter?.to != null) 'to': TimeFormat.toApiUtc(filter!.to!),
          if (q.isNotEmpty) 'q': q.length > 100 ? q.substring(0, 100) : q,
        },
      );
      final body = response.data!;
      final rawItems = body['data'] as List<dynamic>;
      final meta = body['meta'] as Map<String, dynamic>?;
      return TransactionPage(
        items: rawItems
            .whereType<Map<String, dynamic>>()
            .map(TransactionModel.fromJson)
            .toList(growable: false),
        nextCursor: meta?['next_cursor'] as String?,
      );
    } on DioException catch (err) {
      throw ApiException.fromDio(err);
    }
  }

  Future<TransactionModel> getTransaction(String id) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/transactions/$id',
      );
      return TransactionModel.fromJson(
        response.data!['data'] as Map<String, dynamic>,
      );
    } on DioException catch (err) {
      throw ApiException.fromDio(err);
    }
  }

  Future<TransactionModel> createTransaction({
    required String accountId,
    required TransactionType type,
    required Decimal amount,
    required DateTime occurredAt,
    required String idempotencyKey,
    String? categoryId,
    String? receiptId,
    String? merchant,
    String? note,
    TransactionSource source = TransactionSource.manual,
  }) async {
    try {
      final trimmedMerchant = merchant?.trim();
      final trimmedNote = note?.trim();
      final response = await _dio.post<Map<String, dynamic>>(
        '/transactions',
        options: Options(headers: {'Idempotency-Key': idempotencyKey}),
        data: {
          'account_id': accountId,
          'category_id': categoryId,
          'receipt_id': receiptId,
          'type': type.apiValue,
          'amount': Money.toApiString(amount),
          'occurred_at': TimeFormat.toApiUtc(occurredAt),
          if (trimmedMerchant != null && trimmedMerchant.isNotEmpty)
            'merchant': trimmedMerchant,
          if (trimmedNote != null && trimmedNote.isNotEmpty) 'note': trimmedNote,
          'source': source.apiValue,
        },
      );
      return TransactionModel.fromJson(
        response.data!['data'] as Map<String, dynamic>,
      );
    } on DioException catch (err) {
      throw ApiException.fromDio(err);
    }
  }

  Future<TransactionModel> updateTransaction(
    String id,
    UpdateTransactionInput input,
  ) async {
    try {
      final response = await _dio.patch<Map<String, dynamic>>(
        '/transactions/$id',
        data: input.toJson(),
      );
      return TransactionModel.fromJson(
        response.data!['data'] as Map<String, dynamic>,
      );
    } on DioException catch (err) {
      throw ApiException.fromDio(err);
    }
  }

  Future<void> deleteTransaction(String id) async {
    try {
      await _dio.delete<Map<String, dynamic>>('/transactions/$id');
    } on DioException catch (err) {
      throw ApiException.fromDio(err);
    }
  }

  Future<TransferResult> createTransfer({
    required String fromAccountId,
    required String toAccountId,
    required Decimal amount,
    required DateTime occurredAt,
    required String idempotencyKey,
    Decimal? fee,
    String? feeCategoryId,
    String? note,
  }) async {
    try {
      final trimmedNote = note?.trim();
      final response = await _dio.post<Map<String, dynamic>>(
        '/transfers',
        options: Options(headers: {'Idempotency-Key': idempotencyKey}),
        data: {
          'from_account_id': fromAccountId,
          'to_account_id': toAccountId,
          'amount': Money.toApiString(amount),
          if (fee != null && fee > Decimal.zero) 'fee': Money.toApiString(fee),
          if (fee != null && fee > Decimal.zero && feeCategoryId != null)
            'fee_category_id': feeCategoryId,
          'occurred_at': TimeFormat.toApiUtc(occurredAt),
          if (trimmedNote != null && trimmedNote.isNotEmpty) 'note': trimmedNote,
        },
      );
      return TransferResult.fromJson(
        response.data!['data'] as Map<String, dynamic>,
      );
    } on DioException catch (err) {
      throw ApiException.fromDio(err);
    }
  }
}

final transactionRepositoryProvider = Provider<TransactionRepository>((ref) {
  return TransactionRepository(ref.watch(apiDioProvider));
});
