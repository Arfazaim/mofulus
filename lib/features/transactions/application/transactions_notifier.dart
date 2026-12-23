import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../accounts/application/accounts_notifier.dart';
import '../../auth/application/auth_session_notifier.dart';
import '../../reports/application/report_summary_provider.dart';
import '../data/transaction_models.dart';
import '../data/transaction_repository.dart';

class TransactionListState {
  const TransactionListState({
    required this.items,
    required this.nextCursor,
    required this.filter,
    this.isLoadingMore = false,
    this.loadMoreError,
  });

  final List<TransactionModel> items;
  final String? nextCursor;
  final TransactionFilter filter;
  final bool isLoadingMore;
  final String? loadMoreError;

  bool get hasMore => nextCursor != null && nextCursor!.isNotEmpty;

  TransactionListState copyWith({
    List<TransactionModel>? items,
    Object? nextCursor = omitField,
    TransactionFilter? filter,
    bool? isLoadingMore,
    Object? loadMoreError = omitField,
  }) {
    return TransactionListState(
      items: items ?? this.items,
      nextCursor: identical(nextCursor, omitField)
          ? this.nextCursor
          : nextCursor as String?,
      filter: filter ?? this.filter,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      loadMoreError: identical(loadMoreError, omitField)
          ? this.loadMoreError
          : loadMoreError as String?,
    );
  }
}

class TransactionsNotifier extends AsyncNotifier<TransactionListState> {
  TransactionFilter _activeFilter = const TransactionFilter();

  @override
  Future<TransactionListState> build() async {
    final userId = ref.watch(authSessionProvider.select((s) => s.user?.id));
    if (userId == null) {
      return TransactionListState(
        items: const [],
        nextCursor: null,
        filter: _activeFilter,
      );
    }
    return _fetchFirstPage(_activeFilter);
  }

  Future<TransactionListState> _fetchFirstPage(TransactionFilter filter) async {
    final page = await ref.read(transactionRepositoryProvider).listTransactions(
          limit: 50,
          filter: filter,
        );
    return TransactionListState(
      items: page.items,
      nextCursor: page.nextCursor,
      filter: filter,
    );
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => _fetchFirstPage(_activeFilter));
  }

  Future<void> applyFilter(TransactionFilter nextFilter) async {
    _activeFilter = nextFilter;
    await refresh();
  }

  Future<void> loadMore() async {
    final current = state.value;
    if (current == null || !current.hasMore || current.isLoadingMore) return;

    state = AsyncData(
      current.copyWith(isLoadingMore: true, loadMoreError: null),
    );
    try {
      final page = await ref
          .read(transactionRepositoryProvider)
          .listTransactions(
            limit: 50,
            cursor: current.nextCursor,
            filter: current.filter,
          );
      final seenIds = current.items.map((e) => e.id).toSet();
      final merged = [
        ...current.items,
        for (final item in page.items)
          if (seenIds.add(item.id)) item,
      ];
      state = AsyncData(
        current.copyWith(
          items: merged,
          nextCursor: page.nextCursor,
          isLoadingMore: false,
        ),
      );
    } catch (err) {
      state = AsyncData(
        current.copyWith(
          isLoadingMore: false,
          loadMoreError: err.toString(),
        ),
      );
    }
  }
}

final transactionsProvider =
    AsyncNotifierProvider<TransactionsNotifier, TransactionListState>(
  TransactionsNotifier.new,
);

final recentTransactionsProvider =
    FutureProvider<List<TransactionModel>>((ref) async {
  final userId = ref.watch(authSessionProvider.select((s) => s.user?.id));
  if (userId == null) return const [];
  final page = await ref
      .read(transactionRepositoryProvider)
      .listTransactions(limit: 8);
  return page.items;
});

void invalidateMoneyData(WidgetRef ref) {
  ref.invalidate(accountsProvider);
  ref.invalidate(transactionsProvider);
  ref.invalidate(recentTransactionsProvider);
  ref.invalidate(currentMonthSummaryProvider);
}
