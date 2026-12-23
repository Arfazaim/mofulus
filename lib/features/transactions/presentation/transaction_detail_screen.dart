import 'package:decimal/decimal.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/money/idr_input_formatter.dart';
import '../../../core/money/money.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/time/time_format.dart';
import '../../accounts/application/accounts_notifier.dart';
import '../../categories/application/categories_notifier.dart';
import '../../categories/data/category_models.dart';
import '../application/transactions_notifier.dart';
import '../data/transaction_models.dart';
import '../data/transaction_repository.dart';

class TransactionDetailScreen extends ConsumerStatefulWidget {
  const TransactionDetailScreen({
    super.key,
    required this.transactionId,
    this.initialTransaction,
  });

  final String transactionId;
  final TransactionModel? initialTransaction;

  @override
  ConsumerState<TransactionDetailScreen> createState() =>
      _TransactionDetailScreenState();
}

class _TransactionDetailScreenState
    extends ConsumerState<TransactionDetailScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountCtrl = TextEditingController();
  final _merchantCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();

  TransactionModel? _tx;
  bool _loading = false;
  bool _saving = false;
  String? _loadError;
  String? _formError;

  String? _accountId;
  String? _categoryId;
  TransactionType _type = TransactionType.expense;
  DateTime _occurredAt = DateTime.now();

  @override
  void initState() {
    super.initState();
    if (widget.initialTransaction != null) {
      _hydrate(widget.initialTransaction!);
    } else {
      _fetchTransaction();
    }
  }

  void _hydrate(TransactionModel tx) {
    _tx = tx;
    _accountId = tx.accountId;
    _categoryId = tx.categoryId;
    _type = tx.type;
    _occurredAt = tx.occurredAt.toLocal();
    _amountCtrl.text = Money.formatIdr(tx.amount, withSymbol: false);
    _merchantCtrl.text = tx.merchant ?? '';
    _noteCtrl.text = tx.note ?? '';
  }

  Future<void> _fetchTransaction() async {
    setState(() {
      _loading = true;
      _loadError = null;
    });
    try {
      final fetched = await ref
          .read(transactionRepositoryProvider)
          .getTransaction(widget.transactionId);
      if (!mounted) return;
      setState(() {
        _hydrate(fetched);
        _loading = false;
      });
    } on ApiException catch (err) {
      if (!mounted) return;
      setState(() {
        _loadError = err.displayMessage;
        _loading = false;
      });
    }
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _merchantCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDateTime() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _occurredAt,
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (date == null || !mounted) return;

    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_occurredAt),
    );
    if (!mounted) return;

    setState(() {
      _occurredAt = DateTime(
        date.year,
        date.month,
        date.day,
        time?.hour ?? _occurredAt.hour,
        time?.minute ?? _occurredAt.minute,
      );
    });
  }

  Future<void> _save() async {
    final tx = _tx;
    if (tx == null) return;
    setState(() => _formError = null);
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final parsedAmount = Money.tryParseIdrInput(_amountCtrl.text);
    if (parsedAmount == null || parsedAmount <= Decimal.zero) {
      setState(() => _formError = 'Nominal harus lebih dari 0.');
      return;
    }

    setState(() => _saving = true);
    try {
      final merchant = _merchantCtrl.text.trim();
      final note = _noteCtrl.text.trim();
      final input = tx.isTransfer
          ? UpdateTransactionInput(
              amount: parsedAmount,
              occurredAt: _occurredAt,
              note: note.isEmpty ? null : note,
            )
          : UpdateTransactionInput(
              accountId: _accountId,
              categoryId: _categoryId,
              type: _type,
              amount: parsedAmount,
              occurredAt: _occurredAt,
              merchant: merchant.isEmpty ? null : merchant,
              note: note.isEmpty ? null : note,
            );

      await ref
          .read(transactionRepositoryProvider)
          .updateTransaction(tx.id, input);
      invalidateMoneyData(ref);
      if (mounted) {
        Navigator.of(context).pop(true);
      }
    } on ApiException catch (err) {
      if (!mounted) return;
      setState(() => _formError = err.displayMessage);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _delete() async {
    final tx = _tx;
    if (tx == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Transaksi?'),
        content: Text(
          tx.isTransfer
              ? 'Menghapus satu sisi transfer akan menghapus kedua sisi dan membalikkan saldo kedua akun.'
              : 'Transaksi ini akan dihapus dan saldo akun disesuaikan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    setState(() => _saving = true);
    try {
      await ref.read(transactionRepositoryProvider).deleteTransaction(tx.id);
      invalidateMoneyData(ref);
      if (mounted) {
        Navigator.of(context).pop(true);
      }
    } on ApiException catch (err) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _formError = err.displayMessage;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final accounts = ref.watch(accountsProvider).value ?? const [];
    final categories = ref.watch(categoriesProvider).value ?? const [];
    final tx = _tx;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail Transaksi'),
        actions: [
          if (tx != null)
            IconButton(
              tooltip: 'Hapus',
              onPressed: _saving ? null : _delete,
              icon: const Icon(Icons.delete_outline),
            ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : tx == null
              ? Center(child: Text(_loadError ?? 'Transaksi tidak ditemukan.'))
              : SafeArea(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (tx.isTransfer) ...[
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Theme.of(context)
                                    .colorScheme
                                    .secondaryContainer,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                'Transaksi Transfer Antar-Akun. Perubahan nominal, waktu, catatan, atau penghapusan akan memperbarui kedua sisi transfer.',
                                style: TextStyle(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSecondaryContainer,
                                ),
                              ),
                            ),
                            const SizedBox(height: 16),
                          ],
                          if (_formError != null) ...[
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Theme.of(context)
                                    .colorScheme
                                    .errorContainer,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                _formError!,
                                style: TextStyle(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onErrorContainer,
                                ),
                              ),
                            ),
                            const SizedBox(height: 16),
                          ],
                          if (!tx.isTransfer) ...[
                            SegmentedButton<TransactionType>(
                              segments: const [
                                ButtonSegment(
                                  value: TransactionType.expense,
                                  label: Text('Pengeluaran'),
                                ),
                                ButtonSegment(
                                  value: TransactionType.income,
                                  label: Text('Pemasukan'),
                                ),
                              ],
                              selected: {_type},
                              onSelectionChanged: _saving
                                  ? null
                                  : (s) {
                                      if (s.isNotEmpty) {
                                        setState(() {
                                          _type = s.first;
                                          _categoryId = null;
                                        });
                                      }
                                    },
                            ),
                            const SizedBox(height: 16),
                          ],
                          TextFormField(
                            controller: _amountCtrl,
                            keyboardType: TextInputType.number,
                            inputFormatters: const [IdrInputFormatter()],
                            decoration: const InputDecoration(
                              labelText: 'Nominal',
                              prefixText: 'Rp ',
                              border: OutlineInputBorder(),
                            ),
                            validator: (v) {
                              final parsed = Money.tryParseIdrInput(v ?? '');
                              if (parsed == null || parsed <= Decimal.zero) {
                                return 'Nominal harus lebih dari 0.';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 16),
                          if (!tx.isTransfer) ...[
                            DropdownButtonFormField<String>(
                              initialValue:
                                  accounts.any((a) => a.id == _accountId)
                                      ? _accountId
                                      : null,
                              decoration: const InputDecoration(
                                labelText: 'Akun',
                                border: OutlineInputBorder(),
                              ),
                              items: accounts
                                  .map(
                                    (a) => DropdownMenuItem(
                                      value: a.id,
                                      child: Text(a.name),
                                    ),
                                  )
                                  .toList(growable: false),
                              onChanged: _saving
                                  ? null
                                  : (v) => setState(() => _accountId = v),
                            ),
                            const SizedBox(height: 16),
                            DropdownButtonFormField<String?>(
                              initialValue: _filteredCategories(categories)
                                      .any((c) => c.id == _categoryId)
                                  ? _categoryId
                                  : null,
                              decoration: const InputDecoration(
                                labelText: 'Kategori',
                                border: OutlineInputBorder(),
                              ),
                              items: [
                                const DropdownMenuItem<String?>(
                                  value: null,
                                  child: Text('Tanpa Kategori'),
                                ),
                                ..._filteredCategories(categories).map(
                                  (c) => DropdownMenuItem<String?>(
                                    value: c.id,
                                    child: Text(c.name),
                                  ),
                                ),
                              ],
                              onChanged: _saving
                                  ? null
                                  : (v) => setState(() => _categoryId = v),
                            ),
                            const SizedBox(height: 16),
                            TextFormField(
                              controller: _merchantCtrl,
                              maxLength: 200,
                              decoration: const InputDecoration(
                                labelText: 'Merchant / Tujuan',
                                border: OutlineInputBorder(),
                                counterText: '',
                              ),
                            ),
                            const SizedBox(height: 16),
                          ],
                          InkWell(
                            onTap: _saving ? null : _pickDateTime,
                            child: InputDecorator(
                              decoration: const InputDecoration(
                                labelText: 'Tanggal & Waktu',
                                border: OutlineInputBorder(),
                                suffixIcon: Icon(Icons.calendar_today_outlined),
                              ),
                              child: Text(
                                TimeFormat.formatLocalDateTime(_occurredAt),
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: _noteCtrl,
                            maxLength: 1000,
                            maxLines: 2,
                            decoration: const InputDecoration(
                              labelText: 'Catatan',
                              border: OutlineInputBorder(),
                              counterText: '',
                            ),
                          ),
                          const SizedBox(height: 24),
                          FilledButton(
                            onPressed: _saving ? null : _save,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              child: Text(
                                _saving ? 'Menyimpan...' : 'Simpan Perubahan',
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
    );
  }

  List<CategoryModel> _filteredCategories(List<CategoryModel> all) {
    final target = _type == TransactionType.income
        ? CategoryType.income
        : CategoryType.expense;
    return all.where((c) => c.type == target).toList(growable: false);
  }
}
