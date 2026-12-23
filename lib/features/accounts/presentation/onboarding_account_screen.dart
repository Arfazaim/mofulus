import 'package:decimal/decimal.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/money/idr_input_formatter.dart';
import '../../../core/money/money.dart';
import '../../../core/network/api_exception.dart';
import '../../auth/application/auth_session_notifier.dart';
import '../application/accounts_notifier.dart';
import '../data/account_models.dart';
import 'account_type_icon.dart';

class OnboardingAccountScreen extends ConsumerStatefulWidget {
  const OnboardingAccountScreen({super.key});

  @override
  ConsumerState<OnboardingAccountScreen> createState() =>
      _OnboardingAccountScreenState();
}

class _OnboardingAccountScreenState
    extends ConsumerState<OnboardingAccountScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _balanceController = TextEditingController(text: '0');

  AccountType _selectedType = AccountType.bank;
  bool _isSubmitting = false;
  String? _errorMessage;

  @override
  void dispose() {
    _nameController.dispose();
    _balanceController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _errorMessage = null);
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final opening =
        Money.tryParseIdrInput(_balanceController.text) ?? Decimal.zero;

    setState(() => _isSubmitting = true);
    try {
      await ref.read(accountsProvider.notifier).createAccount(
            name: _nameController.text,
            type: _selectedType,
            openingBalance: opening,
          );
    } on ApiException catch (err) {
      if (!mounted) return;
      setState(() => _errorMessage = err.displayMessage);
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final userName = ref.watch(authSessionProvider).user?.name ?? '';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mulai di MoFulus'),
        actions: [
          IconButton(
            tooltip: 'Keluar',
            onPressed: _isSubmitting
                ? null
                : () => ref.read(authSessionProvider.notifier).logout(),
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Halo${userName.isNotEmpty ? ', $userName' : ''}!',
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Tambahkan akun pertama Anda (Bank, E-Wallet, atau Tunai) untuk mulai mencatat transaksi.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 24),
                  if (_errorMessage != null) ...[
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.errorContainer,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        _errorMessage!,
                        style: TextStyle(
                          color: theme.colorScheme.onErrorContainer,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                  TextFormField(
                    controller: _nameController,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                      labelText: 'Nama Akun',
                      hintText: 'Contoh: BCA Utama, GoPay, Dompet Tunai',
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) {
                      final v = value?.trim() ?? '';
                      if (v.isEmpty) return 'Nama akun wajib diisi.';
                      if (v.length > 100) return 'Maksimal 100 karakter.';
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  Text('Tipe Akun', style: theme.textTheme.labelLarge),
                  const SizedBox(height: 8),
                  SegmentedButton<AccountType>(
                    segments: AccountType.values
                        .map(
                          (type) => ButtonSegment<AccountType>(
                            value: type,
                            label: Text(type.label),
                            icon: Icon(iconForAccountType(type), size: 18),
                          ),
                        )
                        .toList(growable: false),
                    selected: {_selectedType},
                    onSelectionChanged: (set) {
                      if (set.isNotEmpty) {
                        setState(() => _selectedType = set.first);
                      }
                    },
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _balanceController,
                    keyboardType: TextInputType.number,
                    inputFormatters: const [IdrInputFormatter()],
                    decoration: const InputDecoration(
                      labelText: 'Saldo Awal',
                      prefixText: 'Rp ',
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) {
                      final parsed = Money.tryParseIdrInput(value ?? '');
                      if (parsed == null) return 'Masukkan saldo awal yang valid.';
                      return null;
                    },
                  ),
                  const SizedBox(height: 24),
                  FilledButton(
                    onPressed: _isSubmitting ? null : _submit,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: _isSubmitting
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text('Buat Akun & Mulai'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
