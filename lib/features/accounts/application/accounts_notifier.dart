import 'package:decimal/decimal.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/application/auth_session_notifier.dart';
import '../data/account_models.dart';
import '../data/account_repository.dart';

class AccountsNotifier extends AsyncNotifier<List<AccountModel>> {
  @override
  Future<List<AccountModel>> build() async {
    final userId = ref.watch(authSessionProvider.select((s) => s.user?.id));
    if (userId == null) return const [];
    return ref.read(accountRepositoryProvider).listAccounts(includeArchived: true);
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref.read(accountRepositoryProvider).listAccounts(includeArchived: true),
    );
  }

  Future<AccountModel> createAccount({
    required String name,
    required AccountType type,
    required Decimal openingBalance,
  }) async {
    final created = await ref.read(accountRepositoryProvider).createAccount(
          name: name,
          type: type,
          openingBalance: openingBalance,
        );
    final current = state.value ?? const [];
    state = AsyncData([...current, created]);
    return created;
  }

  Future<AccountModel> updateAccount(
    String id, {
    String? name,
    AccountType? type,
    bool? isArchived,
  }) async {
    final updated = await ref.read(accountRepositoryProvider).updateAccount(
          id,
          name: name,
          type: type,
          isArchived: isArchived,
        );
    _replaceInState(updated);
    return updated;
  }

  Future<AccountModel> archiveAccount(String id) async {
    final archived = await ref.read(accountRepositoryProvider).archiveAccount(id);
    _replaceInState(archived);
    return archived;
  }

  Future<void> adjustBalance(
    String id, {
    required Decimal actualBalance,
    required String idempotencyKey,
    String? categoryId,
    DateTime? occurredAt,
    String? note,
  }) async {
    await ref.read(accountRepositoryProvider).adjustBalance(
          id,
          actualBalance: actualBalance,
          idempotencyKey: idempotencyKey,
          categoryId: categoryId,
          occurredAt: occurredAt,
          note: note,
        );
    await refresh();
  }

  void _replaceInState(AccountModel updated) {
    final current = state.value ?? const [];
    state = AsyncData([
      for (final item in current)
        if (item.id == updated.id) updated else item,
    ]);
  }
}

final accountsProvider =
    AsyncNotifierProvider<AccountsNotifier, List<AccountModel>>(
  AccountsNotifier.new,
);

final activeAccountsProvider = Provider<List<AccountModel>>((ref) {
  final accounts = ref.watch(accountsProvider).value ?? const [];
  return accounts.where((a) => !a.isArchived).toList(growable: false);
});
