import 'package:decimal/decimal.dart';

import '../../../core/money/money.dart';
import '../../../core/time/time_format.dart';
import '../../accounts/data/account_models.dart';

class ReportPeriodModel {
  const ReportPeriodModel({this.from, this.to});

  final DateTime? from;
  final DateTime? to;

  factory ReportPeriodModel.fromJson(Map<String, dynamic> json) {
    final rawFrom = json['from'] as String?;
    final rawTo = json['to'] as String?;
    return ReportPeriodModel(
      from: rawFrom == null ? null : TimeFormat.parseApiUtc(rawFrom),
      to: rawTo == null ? null : TimeFormat.parseApiUtc(rawTo),
    );
  }
}

class CategorySummaryModel {
  const CategorySummaryModel({
    required this.categoryId,
    required this.categoryName,
    required this.icon,
    required this.color,
    required this.type,
    required this.total,
    required this.transactionCount,
  });

  final String? categoryId;
  final String? categoryName;
  final String? icon;
  final String? color;
  final String type;
  final Decimal total;
  final int transactionCount;

  factory CategorySummaryModel.fromJson(Map<String, dynamic> json) {
    return CategorySummaryModel(
      categoryId: json['category_id'] as String?,
      categoryName: json['category_name'] as String?,
      icon: json['icon'] as String?,
      color: json['color'] as String?,
      type: json['type'] as String,
      total: Money.parse(json['total'] as String),
      transactionCount: (json['transaction_count'] as num).toInt(),
    );
  }
}

class AccountSummaryModel {
  const AccountSummaryModel({
    required this.accountId,
    required this.accountName,
    required this.accountType,
    required this.currency,
    required this.balance,
    required this.isArchived,
    required this.totalIncome,
    required this.totalExpense,
    required this.net,
    required this.transactionCount,
  });

  final String accountId;
  final String accountName;
  final AccountType accountType;
  final String currency;
  final Decimal balance;
  final bool isArchived;
  final Decimal totalIncome;
  final Decimal totalExpense;
  final Decimal net;
  final int transactionCount;

  factory AccountSummaryModel.fromJson(Map<String, dynamic> json) {
    return AccountSummaryModel(
      accountId: json['account_id'] as String,
      accountName: json['account_name'] as String,
      accountType: AccountType.fromApi(json['account_type'] as String),
      currency: json['currency'] as String? ?? 'IDR',
      balance: Money.parse(json['balance'] as String),
      isArchived: json['is_archived'] as bool? ?? false,
      totalIncome: Money.parse(json['total_income'] as String),
      totalExpense: Money.parse(json['total_expense'] as String),
      net: Money.parse(json['net'] as String),
      transactionCount: (json['transaction_count'] as num).toInt(),
    );
  }
}

class ReportSummaryModel {
  const ReportSummaryModel({
    required this.period,
    required this.currency,
    required this.totalIncome,
    required this.totalExpense,
    required this.net,
    required this.transactionCount,
    required this.byCategory,
    required this.byAccount,
  });

  final ReportPeriodModel period;
  final String currency;
  final Decimal totalIncome;
  final Decimal totalExpense;
  final Decimal net;
  final int transactionCount;
  final List<CategorySummaryModel> byCategory;
  final List<AccountSummaryModel> byAccount;

  factory ReportSummaryModel.fromJson(Map<String, dynamic> json) {
    final cats = (json['by_category'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(CategorySummaryModel.fromJson)
        .toList(growable: false);
    final accs = (json['by_account'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(AccountSummaryModel.fromJson)
        .toList(growable: false);

    return ReportSummaryModel(
      period: ReportPeriodModel.fromJson(
        json['period'] as Map<String, dynamic>,
      ),
      currency: json['currency'] as String? ?? 'IDR',
      totalIncome: Money.parse(json['total_income'] as String),
      totalExpense: Money.parse(json['total_expense'] as String),
      net: Money.parse(json['net'] as String),
      transactionCount: (json['transaction_count'] as num).toInt(),
      byCategory: cats,
      byAccount: accs,
    );
  }
}
