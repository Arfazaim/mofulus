import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/money/money.dart';
import '../../../core/time/time_format.dart';
import '../../accounts/application/accounts_notifier.dart';
import '../../categories/application/categories_notifier.dart';
import '../../categories/data/category_icons.dart';
import '../data/transaction_models.dart';

class TransactionListTile extends ConsumerWidget {
  const TransactionListTile({super.key, required this.transaction});

  final TransactionModel transaction;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final accounts = ref.watch(accountsProvider).value ?? const [];
    final categories = ref.watch(categoriesProvider).value ?? const [];
    final theme = Theme.of(context);

    final account = accounts.where((a) => a.id == transaction.accountId).firstOrNull;
    final category = transaction.categoryId == null
        ? null
        : categories.where((c) => c.id == transaction.categoryId).firstOrNull;

    final title = (transaction.merchant?.trim().isNotEmpty ?? false)
        ? transaction.merchant!
        : (category?.name ?? transaction.type.label);

    final subtitleParts = <String>[
      if (account != null) account.name,
      if (category != null && (transaction.merchant?.trim().isNotEmpty ?? false))
        category.name,
      TimeFormat.formatLocalDateTime(transaction.occurredAt),
    ];

    final isCredit = transaction.type.isCredit;
    final amountPrefix = isCredit ? '+' : '-';
    final amountColor = isCredit
        ? const Color(0xFF15803D)
        : (transaction.isTransfer
            ? theme.colorScheme.onSurface
            : theme.colorScheme.error);

    final avatarColor = transaction.isTransfer
        ? theme.colorScheme.secondary
        : parseHexColor(category?.color);
    final iconData = transaction.isTransfer
        ? LucideIcons.arrowLeftRight
        : lucideIconFromName(category?.icon);

    return ListTile(
      onTap: () => context.push('/transactions/${transaction.id}', extra: transaction),
      leading: CircleAvatar(
        backgroundColor: avatarColor.withValues(alpha: 0.14),
        foregroundColor: avatarColor,
        child: Icon(iconData, size: 20),
      ),
      title: Row(
        children: [
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (transaction.isTransfer)
            Padding(
              padding: const EdgeInsets.only(left: 6),
              child: Icon(
                LucideIcons.arrowLeftRight,
                size: 14,
                color: theme.colorScheme.secondary,
              ),
            ),
        ],
      ),
      subtitle: Text(
        subtitleParts.join(' • '),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: Text(
        '$amountPrefix${Money.formatIdr(transaction.amount)}',
        style: theme.textTheme.titleSmall?.copyWith(
          color: amountColor,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
