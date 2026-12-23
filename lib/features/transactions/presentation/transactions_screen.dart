import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/time/time_format.dart';
import '../../accounts/application/accounts_notifier.dart';
import '../../categories/application/categories_notifier.dart';
import '../application/transactions_notifier.dart';
import '../data/transaction_models.dart';
import 'transaction_list_tile.dart';

class TransactionsScreen extends ConsumerStatefulWidget {
  const TransactionsScreen({super.key});

  @override
  ConsumerState<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends ConsumerState<TransactionsScreen> {
  final _searchCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _scrollCtrl.addListener(_onScroll);
  }

  void _onScroll() {
    if (!_scrollCtrl.hasClients) return;
    final pos = _scrollCtrl.position;
    if (pos.pixels >= pos.maxScrollExtent - 200) {
      ref.read(transactionsProvider.notifier).loadMore();
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _onSearchChanged(String query) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      final current =
          ref.read(transactionsProvider).value?.filter ??
          const TransactionFilter();
      ref
          .read(transactionsProvider.notifier)
          .applyFilter(current.copyWith(q: query));
    });
  }

  Future<void> _openFilterSheet(TransactionFilter current) async {
    final accounts = ref.read(accountsProvider).value ?? const [];
    final categories = ref.read(categoriesProvider).value ?? const [];

    var accountId = current.accountId;
    var categoryId = current.categoryId;
    var type = current.type;
    var from = current.from;
    var to = current.to;

    final applied = await showModalBottomSheet<TransactionFilter>(
      context: context,
      isScrollControlled: true,
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                16,
                16,
                16,
                16 + MediaQuery.of(ctx).viewInsets.bottom,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Filter Riwayat',
                        style: Theme.of(ctx).textTheme.titleMedium,
                      ),
                      TextButton(
                        onPressed: () {
                          setSheetState(() {
                            accountId = null;
                            categoryId = null;
                            type = null;
                            from = null;
                            to = null;
                          });
                        },
                        child: const Text('Reset'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String?>(
                    initialValue: accountId,
                    decoration: const InputDecoration(
                      labelText: 'Akun',
                      border: OutlineInputBorder(),
                    ),
                    items: [
                      const DropdownMenuItem(value: null, child: Text('Semua Akun')),
                      ...accounts.map(
                        (a) => DropdownMenuItem(value: a.id, child: Text(a.name)),
                      ),
                    ],
                    onChanged: (v) => setSheetState(() => accountId = v),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String?>(
                    initialValue: categoryId,
                    decoration: const InputDecoration(
                      labelText: 'Kategori',
                      border: OutlineInputBorder(),
                    ),
                    items: [
                      const DropdownMenuItem(
                        value: null,
                        child: Text('Semua Kategori'),
                      ),
                      ...categories.map(
                        (c) => DropdownMenuItem(value: c.id, child: Text(c.name)),
                      ),
                    ],
                    onChanged: (v) => setSheetState(() => categoryId = v),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<TransactionType?>(
                    initialValue: type,
                    decoration: const InputDecoration(
                      labelText: 'Tipe',
                      border: OutlineInputBorder(),
                    ),
                    items: [
                      const DropdownMenuItem(value: null, child: Text('Semua Tipe')),
                      ...TransactionType.values.map(
                        (t) => DropdownMenuItem(value: t, child: Text(t.label)),
                      ),
                    ],
                    onChanged: (v) => setSheetState(() => type = v),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final range = await showDateRangePicker(
                        context: ctx,
                        firstDate: DateTime(2000),
                        lastDate: DateTime.now().add(const Duration(days: 365)),
                        initialDateRange: (from != null && to != null)
                            ? DateTimeRange(start: from!, end: to!)
                            : null,
                      );
                      if (range != null) {
                        setSheetState(() {
                          from = DateTime(
                            range.start.year,
                            range.start.month,
                            range.start.day,
                          );
                          to = DateTime(
                            range.end.year,
                            range.end.month,
                            range.end.day,
                            23,
                            59,
                            59,
                          );
                        });
                      }
                    },
                    icon: const Icon(Icons.date_range),
                    label: Text(
                      (from != null && to != null)
                          ? '${TimeFormat.formatLocalDate(from!)} - ${TimeFormat.formatLocalDate(to!)}'
                          : 'Pilih Rentang Tanggal',
                    ),
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: () {
                      Navigator.of(ctx).pop(
                        TransactionFilter(
                          accountId: accountId,
                          categoryId: categoryId,
                          type: type,
                          from: from,
                          to: to,
                          q: current.q,
                        ),
                      );
                    },
                    child: const Text('Terapkan'),
                  ),
                ],
              ),
            );
          },
        );
      },
    );

    if (applied != null) {
      await ref.read(transactionsProvider.notifier).applyFilter(applied);
    }
  }

  @override
  Widget build(BuildContext context) {
    final txAsync = ref.watch(transactionsProvider);
    final activeFilter = txAsync.value?.filter ?? const TransactionFilter();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Riwayat Transaksi'),
        actions: [
          IconButton(
            tooltip: 'Filter',
            onPressed: () => _openFilterSheet(activeFilter),
            icon: Badge(
              isLabelVisible: activeFilter.hasActiveFilters,
              child: const Icon(Icons.filter_list),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: TextField(
              controller: _searchCtrl,
              maxLength: 100,
              onChanged: _onSearchChanged,
              decoration: InputDecoration(
                hintText: 'Cari merchant atau catatan...',
                prefixIcon: const Icon(Icons.search),
                counterText: '',
                border: const OutlineInputBorder(),
                suffixIcon: _searchCtrl.text.isNotEmpty
                    ? IconButton(
                        onPressed: () {
                          _searchCtrl.clear();
                          _onSearchChanged('');
                          setState(() {});
                        },
                        icon: const Icon(Icons.clear),
                      )
                    : null,
              ),
            ),
          ),
          Expanded(
            child: txAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, _) => Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(err.toString()),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: () =>
                          ref.read(transactionsProvider.notifier).refresh(),
                      child: const Text('Muat Ulang'),
                    ),
                  ],
                ),
              ),
              data: (state) {
                if (state.items.isEmpty) {
                  return RefreshIndicator(
                    onRefresh: () =>
                        ref.read(transactionsProvider.notifier).refresh(),
                    child: ListView(
                      children: const [
                        SizedBox(height: 120),
                        Center(child: Text('Belum ada transaksi.')),
                      ],
                    ),
                  );
                }

                return RefreshIndicator(
                  onRefresh: () =>
                      ref.read(transactionsProvider.notifier).refresh(),
                  child: ListView.separated(
                    controller: _scrollCtrl,
                    itemCount: state.items.length + (state.hasMore ? 1 : 0),
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (ctx, idx) {
                      if (idx >= state.items.length) {
                        if (state.loadMoreError != null) {
                          return Padding(
                            padding: const EdgeInsets.all(16),
                            child: Center(
                              child: TextButton(
                                onPressed: () => ref
                                    .read(transactionsProvider.notifier)
                                    .loadMore(),
                                child: const Text('Gagal memuat lagi. Coba lagi'),
                              ),
                            ),
                          );
                        }
                        return const Padding(
                          padding: EdgeInsets.all(16),
                          child: Center(child: CircularProgressIndicator()),
                        );
                      }
                      return TransactionListTile(transaction: state.items[idx]);
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
