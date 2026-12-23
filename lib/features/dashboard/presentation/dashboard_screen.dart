import 'package:decimal/decimal.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/money/money.dart';
import '../../accounts/application/accounts_notifier.dart';
import '../../accounts/presentation/account_type_icon.dart';
import '../../auth/application/auth_session_notifier.dart';
import '../../reports/application/report_summary_provider.dart';
import '../../scanner/application/pending_share_notifier.dart';
import '../../transactions/application/transactions_notifier.dart';
import '../../transactions/data/transaction_models.dart';
import '../../transactions/presentation/transaction_list_tile.dart';
import '../../../core/presentation/components/neo_card.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/presentation/components/neo_button.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({
    super.key,
    required this.onOpenHistory,
    required this.onOpenAccounts,
  });

  final VoidCallback onOpenHistory;
  final VoidCallback onOpenAccounts;

  void _openQuickActions(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      builder: (sheetCtx) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(LucideIcons.camera),
                title: const Text('Scan / Foto Struk'),
                subtitle: const Text('Otomatis ekstrak nominal & merchant'),
                onTap: () async {
                  Navigator.of(sheetCtx).pop();
                  final picker = ImagePicker();
                  final picked = await picker.pickImage(source: ImageSource.camera);
                  if (picked != null) {
                    ref.read(pendingShareProvider.notifier).enqueueFromCameraOrGallery(picked.path);
                  }
                },
              ),
              ListTile(
                leading: const Icon(LucideIcons.image),
                title: const Text('Dari Galeri'),
                subtitle: const Text('Pilih foto struk/transfer dari galeri'),
                onTap: () async {
                  Navigator.of(sheetCtx).pop();
                  final picker = ImagePicker();
                  final picked = await picker.pickImage(source: ImageSource.gallery);
                  if (picked != null) {
                    ref.read(pendingShareProvider.notifier).enqueueFromCameraOrGallery(picked.path);
                  }
                },
              ),
              ListTile(
                leading: const Icon(LucideIcons.circlePlus),
                title: const Text('Catat Manual / Transfer'),
                subtitle: const Text('Pemasukan, pengeluaran, atau transfer akun'),
                onTap: () {
                  Navigator.of(sheetCtx).pop();
                  context.push('/transactions/new');
                },
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authSessionProvider).user;
    final activeAccounts = ref.watch(activeAccountsProvider);
    final summaryAsync = ref.watch(currentMonthSummaryProvider);
    final recentAsync = ref.watch(recentTransactionsProvider);
    final theme = Theme.of(context);

    final totalBalance = activeAccounts.fold<Decimal>(
      Decimal.zero,
      (sum, acc) => sum + acc.balance,
    );

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('MoFulus'),
            if (user != null)
              Text(
                user.name,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Profil',
            onPressed: () => context.push('/profile'),
            icon: const Icon(LucideIcons.user),
          ),
        ],
      ),
      floatingActionButton: NeoButton(
        isFullWidth: false,
        onPressed: () => _openQuickActions(context),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(LucideIcons.plus),
            SizedBox(width: 8),
            Text('Catat'),
          ],
        ),
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          invalidateMoneyData(ref);
          await Future.wait([
            ref.read(accountsProvider.notifier).refresh(),
            ref.read(recentTransactionsProvider.future).catchError((_) => const <TransactionModel>[]),
          ]);
        },
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
          children: [
            NeoCard(
              color: theme.colorScheme.primaryContainer,
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Total Saldo Aktif',
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: theme.colorScheme.onPrimaryContainer,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      Money.formatIdr(totalBalance),
                      style: theme.textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: theme.colorScheme.onPrimaryContainer,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Akun Anda',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                TextButton(
                  onPressed: onOpenAccounts,
                  child: const Text('Kelola'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (activeAccounts.isEmpty)
              const NeoCard(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('Belum ada akun aktif.'),
                ),
              )
            else
              SizedBox(
                height: 108,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: activeAccounts.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 10),
                  itemBuilder: (ctx, idx) {
                    final account = activeAccounts[idx];
                    return SizedBox(
                      width: 176,
                      child: NeoCard(
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    iconForAccountType(account.type),
                                    size: 18,
                                    color: theme.colorScheme.primary,
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      account.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: theme.textTheme.labelLarge,
                                    ),
                                  ),
                                ],
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    account.type.label,
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color:
                                          theme.colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                  Text(
                                    Money.formatIdr(account.balance),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.titleSmall?.copyWith(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Ringkasan Bulan Ini',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                TextButton(
                  onPressed: () => context.push('/reports'),
                  child: const Text('Detail'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            NeoCard(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: summaryAsync.when(
                  loading: () => const Center(
                    child: Padding(
                      padding: EdgeInsets.all(12),
                      child: CircularProgressIndicator(),
                    ),
                  ),
                  error: (err, _) => Text('Gagal memuat ringkasan: $err'),
                  data: (summary) => Row(
                    children: [
                      Expanded(
                        child: _SummaryMetric(
                          label: 'Masuk',
                          value: Money.formatIdr(summary.totalIncome),
                          color: const Color(0xFF15803D),
                        ),
                      ),
                      Expanded(
                        child: _SummaryMetric(
                          label: 'Keluar',
                          value: Money.formatIdr(summary.totalExpense),
                          color: theme.colorScheme.error,
                        ),
                      ),
                      Expanded(
                        child: _SummaryMetric(
                          label: 'Selisih',
                          value: Money.formatIdr(summary.net),
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Transaksi Terakhir',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                TextButton(
                  onPressed: onOpenHistory,
                  child: const Text('Lihat Semua'),
                ),
              ],
            ),
            NeoCard(
              clipBehavior: Clip.antiAlias,
              child: recentAsync.when(
                loading: () => const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (err, _) => Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text('Gagal memuat transaksi: $err'),
                ),
                data: (items) {
                  if (items.isEmpty) {
                    return const Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(
                        child: Text('Belum ada transaksi. Tekan Catat untuk mulai.'),
                      ),
                    );
                  }
                  return Column(
                    children: [
                      for (var i = 0; i < items.length; i++) ...[
                        if (i > 0) const Divider(height: 1),
                        TransactionListTile(transaction: items[i]),
                      ],
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryMetric extends StatelessWidget {
  const _SummaryMetric({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.labelLarge?.copyWith(
            color: color,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }
}
