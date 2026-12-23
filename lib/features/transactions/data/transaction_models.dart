import 'package:decimal/decimal.dart';

import '../../../core/money/money.dart';
import '../../../core/time/time_format.dart';

const Object omitField = Object();

enum TransactionType {
  income('income', 'Pemasukan'),
  expense('expense', 'Pengeluaran'),
  transferIn('transfer_in', 'Transfer Masuk'),
  transferOut('transfer_out', 'Transfer Keluar');

  const TransactionType(this.apiValue, this.label);

  final String apiValue;
  final String label;

  bool get isCredit => this == income || this == transferIn;

  static TransactionType fromApi(String raw) {
    return TransactionType.values.firstWhere(
      (e) => e.apiValue == raw,
      orElse: () => TransactionType.expense,
    );
  }
}

enum TransactionSource {
  manual('manual'),
  share('share'),
  camera('camera');

  const TransactionSource(this.apiValue);

  final String apiValue;

  static TransactionSource fromApi(String raw) {
    return TransactionSource.values.firstWhere(
      (e) => e.apiValue == raw,
      orElse: () => TransactionSource.manual,
    );
  }
}

class TransactionModel {
  const TransactionModel({
    required this.id,
    required this.accountId,
    required this.categoryId,
    required this.type,
    required this.amount,
    required this.occurredAt,
    required this.merchant,
    required this.note,
    required this.source,
    required this.receiptId,
    required this.transferId,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String accountId;
  final String? categoryId;
  final TransactionType type;
  final Decimal amount;
  final DateTime occurredAt;
  final String? merchant;
  final String? note;
  final TransactionSource source;
  final String? receiptId;
  final String? transferId;
  final DateTime createdAt;
  final DateTime updatedAt;

  bool get isTransfer => transferId != null;

  factory TransactionModel.fromJson(Map<String, dynamic> json) {
    return TransactionModel(
      id: json['id'] as String,
      accountId: json['account_id'] as String,
      categoryId: json['category_id'] as String?,
      type: TransactionType.fromApi(json['type'] as String),
      amount: Money.parse(json['amount'] as String),
      occurredAt: TimeFormat.parseApiUtc(json['occurred_at'] as String),
      merchant: json['merchant'] as String?,
      note: json['note'] as String?,
      source: TransactionSource.fromApi(json['source'] as String? ?? 'manual'),
      receiptId: json['receipt_id'] as String?,
      transferId: json['transfer_id'] as String?,
      createdAt: TimeFormat.parseApiUtc(json['created_at'] as String),
      updatedAt: TimeFormat.parseApiUtc(json['updated_at'] as String),
    );
  }
}

class TransactionPage {
  const TransactionPage({required this.items, required this.nextCursor});

  final List<TransactionModel> items;
  final String? nextCursor;
}

class TransferResult {
  const TransferResult({
    required this.transferId,
    required this.outLeg,
    required this.inLeg,
    this.feeLeg,
  });

  final String transferId;
  final TransactionModel outLeg;
  final TransactionModel inLeg;
  final TransactionModel? feeLeg;

  factory TransferResult.fromJson(Map<String, dynamic> json) {
    final rawFee = json['fee_leg'] as Map<String, dynamic>?;
    return TransferResult(
      transferId: json['transfer_id'] as String,
      outLeg: TransactionModel.fromJson(
        json['out_leg'] as Map<String, dynamic>,
      ),
      inLeg: TransactionModel.fromJson(
        json['in_leg'] as Map<String, dynamic>,
      ),
      feeLeg: rawFee == null ? null : TransactionModel.fromJson(rawFee),
    );
  }
}

class UpdateTransactionInput {
  const UpdateTransactionInput({
    this.accountId,
    this.categoryId = omitField,
    this.type,
    this.amount,
    this.occurredAt,
    this.merchant = omitField,
    this.note = omitField,
  });

  final String? accountId;
  final Object? categoryId;
  final TransactionType? type;
  final Decimal? amount;
  final DateTime? occurredAt;
  final Object? merchant;
  final Object? note;

  Map<String, dynamic> toJson() {
    return {
      if (accountId != null) 'account_id': accountId,
      if (!identical(categoryId, omitField)) 'category_id': categoryId,
      if (type != null) 'type': type!.apiValue,
      if (amount != null) 'amount': Money.toApiString(amount!),
      if (occurredAt != null) 'occurred_at': TimeFormat.toApiUtc(occurredAt!),
      if (!identical(merchant, omitField)) 'merchant': merchant,
      if (!identical(note, omitField)) 'note': note,
    };
  }
}

class TransactionFilter {
  const TransactionFilter({
    this.accountId,
    this.categoryId,
    this.type,
    this.from,
    this.to,
    this.q = '',
  });

  final String? accountId;
  final String? categoryId;
  final TransactionType? type;
  final DateTime? from;
  final DateTime? to;
  final String q;

  bool get hasActiveFilters =>
      accountId != null ||
      categoryId != null ||
      type != null ||
      from != null ||
      to != null ||
      q.trim().isNotEmpty;

  TransactionFilter copyWith({
    Object? accountId = omitField,
    Object? categoryId = omitField,
    Object? type = omitField,
    Object? from = omitField,
    Object? to = omitField,
    String? q,
  }) {
    return TransactionFilter(
      accountId: identical(accountId, omitField)
          ? this.accountId
          : accountId as String?,
      categoryId: identical(categoryId, omitField)
          ? this.categoryId
          : categoryId as String?,
      type: identical(type, omitField) ? this.type : type as TransactionType?,
      from: identical(from, omitField) ? this.from : from as DateTime?,
      to: identical(to, omitField) ? this.to : to as DateTime?,
      q: q ?? this.q,
    );
  }
}
