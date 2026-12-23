import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:decimal/decimal.dart';

import '../../../core/money/money.dart';
import '../../accounts/presentation/account_type_icon.dart';
import '../application/report_summary_provider.dart';

class ReportsScreen extends ConsumerStatefulWidget {
  const ReportsScreen({super.key});

  @override
  ConsumerState<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends ConsumerState<ReportsScreen> {
  DateTime _currentMonth = DateTime.now();

  void _prevMonth() {
    setState(() {
      _currentMonth = DateTime(_currentMonth.year, _currentMonth.month - 1);
    });
  }

  void _nextMonth() {
    setState(() {
      _currentMonth = DateTime(_currentMonth.year, _currentMonth.month + 1);
    });
  }

  Color _parseColor(String? hex) {
    if (hex == null || hex.isEmpty) return Colors.grey;
    final buffer = StringBuffer();
    if (hex.length == 6 || hex.length == 7) buffer.write('ff');
    buffer.write(hex.replaceFirst('#', ''));
    return Color(int.parse(buffer.toString(), radix: 16));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final from = DateTime(_currentMonth.year, _currentMonth.month, 1);
    final to = DateTime(_currentMonth.year, _currentMonth.month + 1, 0, 23, 59, 59);

    final reportAsync = ref.watch(reportSummaryByDateProvider(ReportQueryParams(from: from, to: to)));
    final monthLabel = DateFormat.yMMMM('id_ID').format(from);

    return Scaffold(
      appBar: AppBar(title: const Text('Laporan Bulanan')),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(reportSummaryByDateProvider(ReportQueryParams(from: from, to: to)).future),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(icon: const Icon(LucideIcons.chevronLeft), onPressed: _prevMonth),
                Text(monthLabel, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                IconButton(icon: const Icon(LucideIcons.chevronRight), onPressed: _nextMonth),
              ],
            ),
            const SizedBox(height: 16),
            reportAsync.when(
              loading: () => const Center(child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator())),
              error: (err, _) => Center(child: Text('Gagal memuat: $err')),
              data: (data) {
                final categories = data.byCategory.where((c) => c.total > Decimal.zero).toList();
                categories.sort((a, b) => b.total.compareTo(a.total));
                final maxCatTotal = categories.isEmpty ? Decimal.zero : categories.first.total;

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          children: [
                            Expanded(child: _SummaryMetric(label: 'Pemasukan', value: Money.formatIdr(data.totalIncome), color: const Color(0xFF15803D))),
                            Expanded(child: _SummaryMetric(label: 'Pengeluaran', value: Money.formatIdr(data.totalExpense), color: theme.colorScheme.error)),
                            Expanded(child: _SummaryMetric(label: 'Selisih', value: Money.formatIdr(data.net), color: theme.colorScheme.onSurface)),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    Text('Pengeluaran Kategori', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    if (categories.isEmpty)
                      const Card(child: Padding(padding: EdgeInsets.all(16), child: Text('Belum ada transaksi di bulan ini.')))
                    else
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            children: categories.map((cat) {
                              final ratio = maxCatTotal == Decimal.zero ? 0.0 : (cat.total / maxCatTotal).toDouble();
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: Row(
                                  children: [
                                    Icon(LucideIcons.sparkles, color: _parseColor(cat.color), size: 20), // Fallback icon
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                            children: [
                                              Expanded(child: Text(cat.categoryName ?? 'Lainnya', maxLines: 1, overflow: TextOverflow.ellipsis)),
                                              Text(Money.formatIdr(cat.total), style: const TextStyle(fontWeight: FontWeight.bold)),
                                            ],
                                          ),
                                          const SizedBox(height: 4),
                                          LinearProgressIndicator(
                                            value: ratio,
                                            color: _parseColor(cat.color),
                                            backgroundColor: theme.colorScheme.surfaceContainerHighest,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                      ),
                    const SizedBox(height: 24),
                    Text('Arus Kas per Akun', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    if (data.byAccount.isEmpty)
                      const Card(child: Padding(padding: EdgeInsets.all(16), child: Text('Belum ada data akun.')))
                    else
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            children: data.byAccount.map((acc) {
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: Row(
                                  children: [
                                    Icon(iconForAccountType(acc.accountType), color: theme.colorScheme.primary, size: 20),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          Expanded(child: Text(acc.accountName, maxLines: 1, overflow: TextOverflow.ellipsis)),
                                          Text(Money.formatIdr(acc.net), style: TextStyle(fontWeight: FontWeight.bold, color: acc.net < Decimal.zero ? theme.colorScheme.error : const Color(0xFF15803D))),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryMetric extends StatelessWidget {
  const _SummaryMetric({required this.label, required this.value, required this.color});
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
        const SizedBox(height: 4),
        Text(value, maxLines: 1, overflow: TextOverflow.ellipsis, style: theme.textTheme.labelLarge?.copyWith(color: color, fontWeight: FontWeight.bold)),
      ],
    );
  }
}
