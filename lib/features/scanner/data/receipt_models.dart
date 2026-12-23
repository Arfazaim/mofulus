import 'package:decimal/decimal.dart';

import '../../../core/money/money.dart';
import '../../../core/time/time_format.dart';

enum ReceiptProvider {
  bca('bca'),
  mandiri('mandiri'),
  bri('bri'),
  gopay('gopay'),
  ovo('ovo'),
  dana('dana'),
  shopeepay('shopeepay'),
  jago('jago'),
  seabank('seabank'),
  qris('qris'),
  merchant('merchant'),
  unknown('unknown');

  const ReceiptProvider(this.apiValue);

  final String apiValue;

  bool get isAccountProvider => switch (this) {
        bca ||
        mandiri ||
        bri ||
        gopay ||
        ovo ||
        dana ||
        shopeepay ||
        jago ||
        seabank =>
          true,
        qris || merchant || unknown => false,
      };

  static ReceiptProvider fromApi(String? raw) {
    return ReceiptProvider.values.firstWhere(
      (e) => e.apiValue == raw,
      orElse: () => ReceiptProvider.unknown,
    );
  }
}

enum ReceiptStatus {
  processing('processing'),
  processed('processed'),
  failed('failed'),
  confirmed('confirmed'),
  expired('expired');

  const ReceiptStatus(this.apiValue);

  final String apiValue;

  static ReceiptStatus fromApi(String? raw) {
    return ReceiptStatus.values.firstWhere(
      (e) => e.apiValue == raw,
      orElse: () => ReceiptStatus.processed,
    );
  }
}

class FieldConfidence<T> {
  const FieldConfidence({
    required this.value,
    required this.confidence,
  });

  final T? value;
  final double confidence;

  bool get needsReview => value == null || confidence < 0.75;

  static FieldConfidence<String> stringFromJson(Map<String, dynamic>? json) {
    if (json == null) {
      return const FieldConfidence<String>(value: null, confidence: 0);
    }
    return FieldConfidence<String>(
      value: json['value'] as String?,
      confidence: (json['confidence'] as num?)?.toDouble() ?? 0,
    );
  }

  static FieldConfidence<DateTime> dateTimeFromJson(
    Map<String, dynamic>? json,
  ) {
    if (json == null) {
      return const FieldConfidence<DateTime>(value: null, confidence: 0);
    }
    final raw = json['value'] as String?;
    return FieldConfidence<DateTime>(
      value: raw == null ? null : TimeFormat.parseApiUtc(raw),
      confidence: (json['confidence'] as num?)?.toDouble() ?? 0,
    );
  }
}

class ReceiptDraftModel {
  const ReceiptDraftModel({
    required this.provider,
    required this.amount,
    required this.occurredAt,
    required this.merchant,
    required this.suggestedCategory,
    required this.warnings,
  });

  final ReceiptProvider provider;
  final FieldConfidence<String> amount;
  final FieldConfidence<DateTime> occurredAt;
  final FieldConfidence<String> merchant;
  final FieldConfidence<String> suggestedCategory;
  final List<String> warnings;

  Decimal? get parsedAmount =>
      amount.value == null ? null : Money.tryParse(amount.value!);

  factory ReceiptDraftModel.fromJson(Map<String, dynamic> json) {
    return ReceiptDraftModel(
      provider: ReceiptProvider.fromApi(json['provider'] as String?),
      amount: FieldConfidence.stringFromJson(
        json['amount'] as Map<String, dynamic>?,
      ),
      occurredAt: FieldConfidence.dateTimeFromJson(
        json['occurred_at'] as Map<String, dynamic>?,
      ),
      merchant: FieldConfidence.stringFromJson(
        json['merchant'] as Map<String, dynamic>?,
      ),
      suggestedCategory: FieldConfidence.stringFromJson(
        json['suggested_category'] as Map<String, dynamic>?,
      ),
      warnings: (json['warnings'] as List<dynamic>? ?? const [])
          .whereType<String>()
          .toList(growable: false),
    );
  }
}

class ReceiptModel {
  const ReceiptModel({
    required this.receiptId,
    required this.status,
    required this.draft,
    required this.warnings,
    required this.createdAt,
    required this.expiresAt,
  });

  final String receiptId;
  final ReceiptStatus status;
  final ReceiptDraftModel? draft;
  final List<String> warnings;
  final DateTime createdAt;
  final DateTime? expiresAt;

  List<String> get allWarnings {
    final seen = <String>{};
    final combined = <String>[];
    for (final w in [...warnings, ...?draft?.warnings]) {
      final trimmed = w.trim();
      if (trimmed.isNotEmpty && seen.add(trimmed)) {
        combined.add(trimmed);
      }
    }
    return combined;
  }

  factory ReceiptModel.fromJson(Map<String, dynamic> json) {
    final rawDraft = json['draft'] as Map<String, dynamic>?;
    final rawExpires = json['expires_at'] as String?;
    return ReceiptModel(
      receiptId: json['receipt_id'] as String,
      status: ReceiptStatus.fromApi(json['status'] as String?),
      draft: rawDraft == null ? null : ReceiptDraftModel.fromJson(rawDraft),
      warnings: (json['warnings'] as List<dynamic>? ?? const [])
          .whereType<String>()
          .toList(growable: false),
      createdAt: TimeFormat.parseApiUtc(json['created_at'] as String),
      expiresAt: rawExpires == null ? null : TimeFormat.parseApiUtc(rawExpires),
    );
  }
}
