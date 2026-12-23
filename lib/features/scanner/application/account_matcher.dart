import '../../accounts/data/account_models.dart';
import '../data/receipt_models.dart';

/// Matches `draft.provider` (`bca`, `mandiri`, `gopay`, etc.) by case-insensitive
/// substring against active account names; falls back to [lastUsedAccountId]
/// or the first active account when `qris`/unmatched.
AccountModel? matchAccountForDraft({
  required ReceiptProvider provider,
  required List<AccountModel> activeAccounts,
  String? lastUsedAccountId,
}) {
  if (activeAccounts.isEmpty) return null;

  if (provider.isAccountProvider) {
    final keyword = provider.apiValue.toLowerCase();
    for (final account in activeAccounts) {
      if (account.name.toLowerCase().contains(keyword)) {
        return account;
      }
    }
  }

  if (lastUsedAccountId != null) {
    for (final account in activeAccounts) {
      if (account.id == lastUsedAccountId) {
        return account;
      }
    }
  }

  return activeAccounts.first;
}
