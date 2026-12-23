import 'package:decimal/decimal.dart';

import '../../../core/money/money.dart';
import '../../../core/time/time_format.dart';

enum AccountType {
  bank('bank', 'Bank'),
  ewallet('ewallet', 'E-Wallet'),
  cash('cash', 'Tunai');

  const AccountType(this.apiValue, this.label);

  final String apiValue;
  final String label;

  static AccountType fromApi(String raw) {
    return AccountType.values.firstWhere(
      (e) => e.apiValue == raw,
      orElse: () => AccountType.bank,
    );
  }
}

class AccountModel {
  const AccountModel({
    required this.id,
    required this.name,
    required this.type,
    required this.currency,
    required this.openingBalance,
    required this.balance,
    required this.isArchived,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String name;
  final AccountType type;
  final String currency;
  final Decimal openingBalance;
  final Decimal balance;
  final bool isArchived;
  final DateTime createdAt;
  final DateTime updatedAt;

  factory AccountModel.fromJson(Map<String, dynamic> json) {
    return AccountModel(
      id: json['id'] as String,
      name: json['name'] as String,
      type: AccountType.fromApi(json['type'] as String),
      currency: json['currency'] as String? ?? 'IDR',
      openingBalance: Money.parse(json['opening_balance'] as String),
      balance: Money.parse(json['balance'] as String),
      isArchived: json['is_archived'] as bool? ?? false,
      createdAt: TimeFormat.parseApiUtc(json['created_at'] as String),
      updatedAt: TimeFormat.parseApiUtc(json['updated_at'] as String),
    );
  }
}
