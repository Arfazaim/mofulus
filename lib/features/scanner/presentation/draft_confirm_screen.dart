import 'dart:typed_data';

import 'package:decimal/decimal.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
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
import '../../transactions/application/transactions_notifier.dart';
import '../../transactions/data/transaction_models.dart';
import '../../transactions/data/transaction_repository.dart';
import '../application/account_matcher.dart';
import '../data/receipt_models.dart';
import '../data/receipt_repository.dart';
import '../../../core/presentation/components/neo_card.dart';
import '../../../core/presentation/components/neo_button.dart';

class DraftConfirmArgs {
  const DraftConfirmArgs({
    required this.receipt,
    required this.source,
    this.imageBytes,
  });

  final ReceiptModel receipt;
  final Uint8List? imageBytes;
  final TransactionSource source;
}

class DraftConfirmScreen extends ConsumerStatefulWidget {
  const DraftConfirmScreen({super.key, required this.args});

  final DraftConfirmArgs args;

  @override
  ConsumerState<DraftConfirmScreen> createState() => _DraftConfirmScreenState();
}

class _DraftConfirmScreenState extends ConsumerState<DraftConfirmScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountCtrl = TextEditingController();
  final _merchantCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();
  final String _idempotencyKey = const Uuid().v4();

  Uint8List? _imageBytes;
  String? _accountId;
  String? _autoMatchedHint;
  String? _categoryId;
  TransactionType _type = TransactionType.expense;
  DateTime _occurredAt = DateTime.now();
  bool _initializedAccount = false;
  bool _initializedCategory = false;
  bool _isSubmitting = false;
  String? _bannerError;

  static const _reviewBorderColor = Color(0xFFD97706);

  @override
  void initState() {
    super.initState();
    _imageBytes = widget.args.imageBytes;
    _hydrateFromDraft();
    _loadDefaultAccount();
    if (_imageBytes == null) {
      _loadRemoteImage();
    }
  }

  void _hydrateFromDraft() {
    final draft = widget.args.receipt.draft;
    if (draft == null) return;

    final parsedAmount = draft.parsedAmount;
    if (parsedAmount != null) {
      _amountCtrl.text = Money.formatIdr(parsedAmount, withSymbol: false);
    }
    if (draft.merchant.value != null) {
      _merchantCtrl.text = draft.merchant.value!;
    }
    if (draft.occurredAt.value != null) {
      _occurredAt = draft.occurredAt.value!.toLocal();
    }
    _categoryId = draft.suggestedCategory.value;
  }

  Future<void> _loadRemoteImage() async {
    try {
      final bytes = await ref
          .read(receiptRepositoryProvider)
          .getReceiptImageBytes(widget.args.receipt.receiptId);
      if (mounted && bytes.isNotEmpty) {
        setState(() => _imageBytes = bytes);
      }
    } catch (_) {}
  }

  Future<void> _loadDefaultAccount() async {
    final lastUsed = await ref.read(appPreferencesProvider).getLastUsedAccountId();
    if (!mounted) return;
    _tryAssignAccount(ref.read(activeAccountsProvider), lastUsed);
  }

  void _tryAssignAccount(
    List<AccountModel> activeAccounts,
    String? lastUsedAccountId,
  ) {
    if (_initializedAccount || activeAccounts.isEmpty) return;
    final provider =
        widget.args.receipt.draft?.provider ?? ReceiptProvider.unknown;
    final matched = matchAccountForDraft(
      provider: provider,
      activeAccounts: activeAccounts,
      lastUsedAccountId: lastUsedAccountId,
    );
    if (matched == null) return;

    final matchedByProvider = provider.isAccountProvider &&
        matched.name.toLowerCase().contains(provider.apiValue.toLowerCase());

    setState(() {
      _initializedAccount = true;
      _accountId = matched.id;
      _autoMatchedHint = matchedByProvider
          ? 'Otomatis dipilih sesuai provider ${provider.apiValue.toUpperCase()}'
          : null;
    });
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

  void _openFullScreenZoom(Uint8List bytes) {
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog.fullscreen(
        child: Scaffold(
          appBar: AppBar(title: const Text('Foto Struk')),
          body: Center(
            child: InteractiveViewer(
              minScale: 0.8,
              maxScale: 5.0,
              child: Image.memory(bytes),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _submit() async {
    setState(() => _bannerError = null);
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final amount = Money.tryParseIdrInput(_amountCtrl.text);
    if (amount == null || amount <= Decimal.zero) {
      setState(() => _bannerError = 'Nominal harus lebih dari 0.');
      return;
    }
    if (_accountId == null) {
      setState(() => _bannerError = 'Pilih akun terlebih dahulu.');
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      await ref.read(transactionRepositoryProvider).createTransaction(
            accountId: _accountId!,
            categoryId: _categoryId,
            receiptId: widget.args.receipt.receiptId,
            type: _type,
            amount: amount,
            occurredAt: _occurredAt,
            merchant: _merchantCtrl.text,
            note: _noteCtrl.text,
            source: widget.args.source,
            idempotencyKey: _idempotencyKey,
          );
      await ref.read(appPreferencesProvider).setLastUsedAccountId(_accountId!);
      invalidateMoneyData(ref);
      if (mounted) {
        context.go('/home');
      }
    } on ApiException catch (err) {
      if (!mounted) return;
      setState(() => _bannerError = err.displayMessage);
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  InputDecoration _decoratedField({
    required String label,
    String? prefixText,
    String? helperText,
    Widget? suffixIcon,
    required bool needsReview,
  }) {
    final borderSide = needsReview
        ? const BorderSide(color: _reviewBorderColor, width: 1.8)
        : null;
    return InputDecoration(
      labelText: label,
      prefixText: prefixText,
      helperText: helperText,
      border: const OutlineInputBorder(),
      enabledBorder: borderSide != null
          ? OutlineInputBorder(borderSide: borderSide)
          : null,
      suffix: needsReview ? const _NeedsReviewBadge() : null,
      suffixIcon: suffixIcon,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final activeAccounts = ref.watch(activeAccountsProvider);
    final allCategories = ref.watch(categoriesProvider).value ?? const [];
    final draft = widget.args.receipt.draft;
    final warnings = widget.args.receipt.allWarnings;

    if (!_initializedAccount && activeAccounts.isNotEmpty) {
      _tryAssignAccount(activeAccounts, null);
    }

    final targetCatType = _type == TransactionType.income
        ? CategoryType.income
        : CategoryType.expense;
    final filteredCategories = allCategories
        .where((c) => c.type == targetCatType)
        .toList(growable: false);

    if (!_initializedCategory && allCategories.isNotEmpty) {
      _initializedCategory = true;
      if (_categoryId != null &&
          !filteredCategories.any((c) => c.id == _categoryId)) {
        _categoryId = null;
      }
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Konfirmasi Struk')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_imageBytes != null) ...[
                  NeoCard(
                    padding: EdgeInsets.zero,
                    child: Stack(
                      children: [
                        SizedBox(
                          height: 190,
                          width: double.infinity,
                          child: InteractiveViewer(
                            minScale: 1,
                            maxScale: 4,
                            child: Image.memory(
                              _imageBytes!,
                              fit: BoxFit.contain,
                            ),
                          ),
                        ),
                        Positioned(
                          right: 8,
                          bottom: 8,
                          child: FilledButton.tonalIcon(
                            onPressed: () => _openFullScreenZoom(_imageBytes!),
                            icon: const Icon(Icons.zoom_in, size: 18),
                            label: const Text('Perbesar'),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                if (warnings.isNotEmpty) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF3C7),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: _reviewBorderColor),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Catatan Pemeriksaan',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF92400E),
                          ),
                        ),
                        const SizedBox(height: 4),
                        for (final w in warnings)
                          Text(
                            '• $w',
                            style: const TextStyle(color: Color(0xFF92400E)),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                if (_bannerError != null) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.errorContainer,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      _bannerError!,
                      style: TextStyle(
                        color: theme.colorScheme.onErrorContainer,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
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
                  onSelectionChanged: _isSubmitting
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
                TextFormField(
                  controller: _amountCtrl,
                  keyboardType: TextInputType.number,
                  inputFormatters: const [IdrInputFormatter()],
                  style: theme.textTheme.headlineSmall,
                  decoration: _decoratedField(
                    label: 'Nominal',
                    prefixText: 'Rp ',
                    needsReview: draft?.amount.needsReview ?? true,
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
                DropdownButtonFormField<String>(
                  initialValue:
                      activeAccounts.any((a) => a.id == _accountId)
                          ? _accountId
                          : null,
                  decoration: InputDecoration(
                    labelText: 'Akun',
                    helperText: _autoMatchedHint,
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
                const SizedBox(height: 16),
                DropdownButtonFormField<String?>(
                  initialValue:
                      filteredCategories.any((c) => c.id == _categoryId)
                          ? _categoryId
                          : null,
                  decoration: _decoratedField(
                    label: 'Kategori (opsional)',
                    needsReview: draft?.suggestedCategory.needsReview ?? false,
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
                  maxLength: 200,
                  textCapitalization: TextCapitalization.words,
                  decoration: _decoratedField(
                    label: 'Merchant / Tujuan',
                    needsReview: draft?.merchant.needsReview ?? true,
                  ).copyWith(counterText: ''),
                ),
                const SizedBox(height: 16),
                InkWell(
                  onTap: _isSubmitting ? null : _pickDateTime,
                  child: InputDecorator(
                    decoration: _decoratedField(
                      label: 'Tanggal & Waktu',
                      needsReview: draft?.occurredAt.needsReview ?? true,
                      suffixIcon: const Icon(Icons.calendar_today_outlined),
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
                NeoButton(
                  onPressed:
                      (_isSubmitting || activeAccounts.isEmpty) ? null : _submit,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: _isSubmitting
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Simpan & Konfirmasi'),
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

class _NeedsReviewBadge extends StatelessWidget {
  const _NeedsReviewBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: const Color(0xFFFEF3C7),
        borderRadius: BorderRadius.circular(8),
      ),
      child: const Text(
        'Perlu dicek',
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: Color(0xFF92400E),
        ),
      ),
    );
  }
}
