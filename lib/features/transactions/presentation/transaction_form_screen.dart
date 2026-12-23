import 'package:decimal/decimal.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

import '../../../core/money/idr_input_formatter.dart';
import '../../../core/money/money.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/storage/app_preferences.dart';
import '../../../core/time/time_format.dart';
import '../../accounts/application/accounts_notifier.dart';
import '../../accounts/data/account_models.dart';
import '../../categories/application/categories_notifier.dart';
import '../../categories/data/category_models.dart';
import '../application/transactions_notifier.dart';
import '../data/transaction_models.dart';
import '../data/transaction_repository.dart';

enum _FormMode { expense, income, transfer }

class TransactionFormScreen extends ConsumerStatefulWidget {
  const TransactionFormScreen({super.key});

  @override
  ConsumerState<TransactionFormScreen> createState() =>
      _TransactionFormScreenState();
}

class _TransactionFormScreenState extends ConsumerState<TransactionFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountCtrl = TextEditingController();
  final _feeCtrl = TextEditingController();
  final _merchantCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();

  // Generated once per form screen session so retries stay idempotent.
  final String _idempotencyKey = const Uuid().v4();

  _FormMode _mode = _FormMode.expense;
  String? _accountId;
  String? _toAccountId;
  String? _categoryId;
  String? _feeCategoryId;
  DateTime _occurredAt = DateTime.now();
  bool _initializedAccount = false;
  bool _isSubmitting = false;
  String? _bannerError;

  @override
  void initState() {
    super.initState();
    _loadDefaultAccount();
  }

  Future<void> _loadDefaultAccount() async {
    final lastUsed = await ref.read(appPreferencesProvider).getLastUsedAccountId();
    if (!mounted) return;
    final active = ref.read(activeAccountsProvider);
    if (_initializedAccount || active.isEmpty) return;
    setState(() {
      _initializedAccount = true;
      _accountId = active.any((a) => a.id == lastUsed)
          ? lastUsed
          : active.first.id;
      if (active.length > 1) {
        _toAccountId = active.firstWhere((a) => a.id != _accountId).id;
      }
    });
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _feeCtrl.dispose();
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

  Future<void> _submit(List<AccountModel> activeAccounts) async {
    setState(() => _bannerError = null);
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final amount = Money.tryParseIdrInput(_amountCtrl.text);
    if (amount == null || amount <= Decimal.zero) {
      setState(() => _bannerError = 'Nominal harus lebih besar dari 0.');
      return;
    }

    if (_accountId == null) {
      setState(() => _bannerError = 'Pilih akun terlebih dahulu.');
      return;
    }

    if (_mode == _FormMode.transfer) {
      if (_toAccountId == null) {
        setState(() => _bannerError = 'Pilih akun tujuan transfer.');
        return;
      }
      if (_accountId == _toAccountId) {
        setState(
          () => _bannerError = 'Akun asal dan akun tujuan tidak boleh sama.',
        );
        return;
      }
    }

    setState(() => _isSubmitting = true);
    try {
      final repo = ref.read(transactionRepositoryProvider);
      if (_mode == _FormMode.transfer) {
        final fee = Money.tryParseIdrInput(_feeCtrl.text);
        await repo.createTransfer(
          fromAccountId: _accountId!,
          toAccountId: _toAccountId!,
          amount: amount,
          fee: fee,
          feeCategoryId: _feeCategoryId,
          occurredAt: _occurredAt,
          note: _noteCtrl.text,
          idempotencyKey: _idempotencyKey,
        );
      } else {
        await repo.createTransaction(
          accountId: _accountId!,
          categoryId: _categoryId,
          type: _mode == _FormMode.income
              ? TransactionType.income
              : TransactionType.expense,
          amount: amount,
          occurredAt: _occurredAt,
          merchant: _merchantCtrl.text,
          note: _noteCtrl.text,
          source: TransactionSource.manual,
          idempotencyKey: _idempotencyKey,
        );
        await ref.read(appPreferencesProvider).setLastUsedAccountId(_accountId!);
      }

      invalidateMoneyData(ref);
      if (mounted) {
        Navigator.of(context).pop(true);
      }
    } on ApiException catch (err) {
      if (!mounted) return;
      setState(() => _bannerError = err.displayMessage);
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final activeAccounts = ref.watch(activeAccountsProvider);
    final categories = ref.watch(categoriesProvider).value ?? const [];

    if (!_initializedAccount && activeAccounts.isNotEmpty) {
      _initializedAccount = true;
      _accountId ??= activeAccounts.first.id;
      if (activeAccounts.length > 1) {
        _toAccountId ??=
            activeAccounts.firstWhere((a) => a.id != _accountId).id;
      }
    }

    final targetCatType = _mode == _FormMode.income
        ? CategoryType.income
        : CategoryType.expense;
    final filteredCategories = categories
        .where((c) => c.type == targetCatType)
        .toList(growable: false);

    return Scaffold(
      appBar: AppBar(title: const Text('Catat Transaksi')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SegmentedButton<_FormMode>(
                  segments: const [
                    ButtonSegment(
                      value: _FormMode.expense,
                      label: Text('Keluar'),
                    ),
                    ButtonSegment(
                      value: _FormMode.income,
                      label: Text('Masuk'),
                    ),
                    ButtonSegment(
                      value: _FormMode.transfer,
                      label: Text('Transfer'),
                    ),
                  ],
                  selected: {_mode},
                  onSelectionChanged: _isSubmitting
                      ? null
                      : (s) {
                          if (s.isNotEmpty) {
                            setState(() {
                              _mode = s.first;
                              _categoryId = null;
                            });
                          }
                        },
                ),
                const SizedBox(height: 16),
                if (_bannerError != null) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.errorContainer,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      _bannerError!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onErrorContainer,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                TextFormField(
                  controller: _amountCtrl,
                  keyboardType: TextInputType.number,
                  inputFormatters: const [IdrInputFormatter()],
                  style: Theme.of(context).textTheme.headlineSmall,
                  decoration: const InputDecoration(
                    labelText: 'Nominal',
                    prefixText: 'Rp ',
                    border: OutlineInputBorder(),
                  ),
                  validator: (v) {
                    final parsed = Money.tryParseIdrInput(v ?? '');
                    if (parsed == null || parsed <= Decimal.zero) {
                      return 'Masukkan nominal lebih dari 0.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue:
                      activeAccounts.any((a) => a.id == _accountId)
                          ? _accountId
                          : null,
                  decoration: InputDecoration(
                    labelText: _mode == _FormMode.transfer
                        ? 'Dari Akun'
                        : 'Akun',
                    border: const OutlineInputBorder(),
                  ),
                  items: activeAccounts
                      .map(
                        (a) => DropdownMenuItem(
                          value: a.id,
                          child: Text('${a.name} (${Money.formatIdr(a.balance)})'),
                        ),
                      )
                      .toList(growable: false),
                  onChanged: _isSubmitting
                      ? null
                      : (v) => setState(() => _accountId = v),
                  validator: (v) => v == null ? 'Pilih akun.' : null,
                ),
                if (_mode == _FormMode.transfer) ...[
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    initialValue:
                        activeAccounts.any((a) => a.id == _toAccountId)
                            ? _toAccountId
                            : null,
                    decoration: const InputDecoration(
                      labelText: 'Ke Akun',
                      border: OutlineInputBorder(),
                    ),
                    items: activeAccounts
                        .map(
                          (a) => DropdownMenuItem(
                            value: a.id,
                            child: Text(
                              '${a.name} (${Money.formatIdr(a.balance)})',
                            ),
                          ),
                        )
                        .toList(growable: false),
                    onChanged: _isSubmitting
                        ? null
                        : (v) => setState(() => _toAccountId = v),
                    validator: (v) {
                      if (v == null) return 'Pilih akun tujuan.';
                      if (v == _accountId) return 'Harus berbeda dari akun asal.';
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _feeCtrl,
                    keyboardType: TextInputType.number,
                    inputFormatters: const [IdrInputFormatter()],
                    decoration: const InputDecoration(
                      labelText: 'Biaya Admin (opsional)',
                      prefixText: 'Rp ',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ] else ...[
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String?>(
                    initialValue:
                        filteredCategories.any((c) => c.id == _categoryId)
                            ? _categoryId
                            : null,
                    decoration: const InputDecoration(
                      labelText: 'Kategori (opsional)',
                      border: OutlineInputBorder(),
                    ),
                    items: [
                      const DropdownMenuItem<String?>(
                        value: null,
                        child: Text('Tanpa Kategori'),
                      ),
                      ...filteredCategories.map(
                        (c) => DropdownMenuItem<String?>(
                          value: c.id,
                          child: Text(c.name),
                        ),
                      ),
                    ],
                    onChanged: _isSubmitting
                        ? null
                        : (v) => setState(() => _categoryId = v),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _merchantCtrl,
                    textCapitalization: TextCapitalization.words,
                    maxLength: 200,
                    decoration: const InputDecoration(
                      labelText: 'Merchant / Tujuan (opsional)',
                      border: OutlineInputBorder(),
                      counterText: '',
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                InkWell(
                  onTap: _isSubmitting ? null : _pickDateTime,
                  borderRadius: BorderRadius.circular(4),
                  child: InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'Tanggal & Waktu',
                      border: OutlineInputBorder(),
                      suffixIcon: Icon(Icons.calendar_today_outlined),
                    ),
                    child: Text(TimeFormat.formatLocalDateTime(_occurredAt)),
                  ),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _noteCtrl,
                  maxLength: 1000,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Catatan (opsional)',
                    border: OutlineInputBorder(),
                    counterText: '',
                  ),
                ),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed:
                      (_isSubmitting || activeAccounts.isEmpty)
                          ? null
                          : () => _submit(activeAccounts),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: _isSubmitting
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Simpan Transaksi'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
