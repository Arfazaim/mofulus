import 'dart:convert';
import 'dart:typed_data';

import 'package:decimal/decimal.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mofulus/features/transactions/data/transaction_models.dart';
import 'package:mofulus/features/transactions/data/transaction_repository.dart';

class _RecordingAdapter implements HttpClientAdapter {
  _RecordingAdapter(this.handler);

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

void main() {
  group('UpdateTransactionInput', () {
    test('omits untouched fields and serializes explicit null category_id', () {
      const untouched = UpdateTransactionInput(note: 'Updated');
      final untouchedJson = untouched.toJson();
      expect(untouchedJson.containsKey('category_id'), isFalse);
      expect(untouchedJson['note'], 'Updated');

      const clearedCategory = UpdateTransactionInput(categoryId: null);
      final clearedJson = clearedCategory.toJson();
      expect(clearedJson.containsKey('category_id'), isTrue);
      expect(clearedJson['category_id'], isNull);
    });
  });

  group('TransactionRepository idempotency', () {
    test('sends Idempotency-Key header and treats 201 & 200 replay as success',
        () async {
      final seenKeys = <String?>[];
      var callCount = 0;

      final dio = Dio(BaseOptions(baseUrl: 'https://api.test/api/v1'))
        ..httpClientAdapter = _RecordingAdapter((options) async {
          callCount++;
          seenKeys.add(options.headers['Idempotency-Key'] as String?);
          final status = callCount == 1 ? 201 : 200;
          return ResponseBody.fromString(
            jsonEncode({
              'data': {
                'id': 'tx-1',
                'account_id': 'acc-1',
                'category_id': null,
                'type': 'expense',
                'amount': '45000.00',
                'occurred_at': '2026-12-23T12:15:00Z',
                'merchant': 'Kopi Kenangan',
                'note': null,
                'source': 'manual',
                'receipt_id': null,
                'transfer_id': null,
                'created_at': '2026-12-23T12:15:00Z',
                'updated_at': '2026-12-23T12:15:00Z',
              },
            }),
            status,
            headers: {
              Headers.contentTypeHeader: [Headers.jsonContentType],
            },
          );
        });

      final repo = TransactionRepository(dio);
      final occurredAt = DateTime.utc(2026, 12, 23, 12, 15);

      final first = await repo.createTransaction(
        accountId: 'acc-1',
        type: TransactionType.expense,
        amount: Decimal.parse('45000'),
        occurredAt: occurredAt,
        merchant: 'Kopi Kenangan',
        idempotencyKey: 'idem-uuid-1',
      );
      final replay = await repo.createTransaction(
        accountId: 'acc-1',
        type: TransactionType.expense,
        amount: Decimal.parse('45000'),
        occurredAt: occurredAt,
        merchant: 'Kopi Kenangan',
        idempotencyKey: 'idem-uuid-1',
      );

      expect(seenKeys, ['idem-uuid-1', 'idem-uuid-1']);
      expect(first.id, 'tx-1');
      expect(replay.id, 'tx-1');
      expect(first.amount, Decimal.parse('45000.00'));
    });
  });
}
