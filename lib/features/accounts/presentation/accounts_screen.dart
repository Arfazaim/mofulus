import 'package:decimal/decimal.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

import '../../../core/money/idr_input_formatter.dart';
import '../../../core/money/money.dart';
import '../../../core/network/api_exception.dart';
import '../../reports/application/report_summary_provider.dart';
import '../../transactions/application/transactions_notifier.dart';
import '../application/accounts_notifier.dart';
import '../data/account_models.dart';
import 'account_type_icon.dart';

class AccountsScreen extends ConsumerStatefulWidget {
  const AccountsScreen({super.key});

  @override
  ConsumerState<AccountsScreen> createState() => _AccountsScreenState();
}

class _AccountsScreenState extends ConsumerState<AccountsScreen> {
  bool _showArchived = false;

  Future<void> _openAccountDialog({AccountModel? existing}) async {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final balanceCtrl = TextEditingController(text: '0');
    var selectedType = existing?.type ?? AccountType.bank;
    final formKey = GlobalKey<FormState>();
    String? errorMsg;
    var saving = false;

    await showDialog<void>(
      context: context,
      builder: (dialogCtx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            return AlertDialog(
              title: Text(existing == null ? 'Tambah Akun' : 'Ubah Akun'),
              content: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (errorMsg != null) ...[
                      Text(
                        errorMsg!,
                        style: TextStyle(color: Theme.of(ctx).colorScheme.error),
                      ),
                      const SizedBox(height: 8),
                    ],
                    TextFormField(
                      controller: nameCtrl,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(
                        labelText: 'Nama Akun',
                        border: OutlineInputBorder(),
                      ),
                      validator: (v) {
                        if ((v?.trim() ?? '').isEmpty) {
                          return 'Nama akun wajib diisi.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<AccountType>(
                      initialValue: selectedType,
                      decoration: const InputDecoration(
                        labelText: 'Tipe Akun',
                        border: OutlineInputBorder(),
                      ),
                      items: AccountType.values
                          .map(
                            (t) => DropdownMenuItem(
                              value: t,
                              child: Text(t.label),
                            ),
                          )
                          .toList(growable: false),
                      onChanged: saving
                          ? null
                          : (v) {
                              if (v != null) {
                                setDialogState(() => selectedType = v);
                              }
                            },
                    ),
                    if (existing == null) ...[
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: balanceCtrl,
                        keyboardType: TextInputType.number,
                        inputFormatters: const [IdrInputFormatter()],
                        decoration: const InputDecoration(
                          labelText: 'Saldo Awal',
                          prefixText: 'Rp ',
                          border: OutlineInputBorder(),
                        ),
                        validator: (v) {
                          if (Money.tryParseIdrInput(v ?? '') == null) {
                            return 'Nominal tidak valid.';
                          }
                          return null;
                        },
                      ),
                    ],
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: saving ? null : () => Navigator.of(ctx).pop(),
                  child: const Text('Batal'),
                ),
                FilledButton(
                  onPressed: saving
                      ? null
                      : () async {
                          if (!(formKey.currentState?.validate() ?? false)) {
                            return;
                          }
                          setDialogState(() {
                            saving = true;
                            errorMsg = null;
                          });
                          try {
                            final notifier =
                                ref.read(accountsProvider.notifier);
                            if (existing == null) {
                              final opening = Money.tryParseIdrInput(
                                    balanceCtrl.text,
                                  ) ??
                                  Decimal.zero;
                              await notifier.createAccount(
                                name: nameCtrl.text,
                                type: selectedType,
                                openingBalance: opening,
                              );
                            } else {
                              await notifier.updateAccount(
                                existing.id,
                                name: nameCtrl.text,
                                type: selectedType,
                              );
                            }
                            ref.invalidate(currentMonthSummaryProvider);
                            if (ctx.mounted) Navigator.of(ctx).pop();
                          } on ApiException catch (err) {
                            setDialogState(() {
                              saving = false;
                              errorMsg = err.displayMessage;
                            });
                          }
                        },
                  child: Text(saving ? 'Menyimpan...' : 'Simpan'),
                ),
              ],
            );
          },
        );
      },
    );

    nameCtrl.dispose();
    balanceCtrl.dispose();
  }

  Future<void> _openAdjustBalanceDialog(AccountModel account) async {
    final balanceCtrl = TextEditingController(
      text: Money.formatIdr(account.balance, withSymbol: false),
    );
    final noteCtrl = TextEditingController(text: 'Penyesuaian saldo');
    final formKey = GlobalKey<FormState>();
    // One idempotency key per modal open so network retries never duplicate adjustments.
    final idempotencyKey = const Uuid().v4();
    String? errorMsg;
    var saving = false;

    await showDialog<void>(
      context: context,
      builder: (dialogCtx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            return AlertDialog(
              title: Text('Sesuaikan Saldo (${account.name})'),
              content: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Saldo tercatat: ${Money.formatIdr(account.balance)}',
                      style: Theme.of(ctx).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 12),
                    if (errorMsg != null) ...[
                      Text(
                        errorMsg!,
                        style: TextStyle(color: Theme.of(ctx).colorScheme.error),
                      ),
                      const SizedBox(height: 8),
                    ],
                    TextFormField(
                      controller: balanceCtrl,
                      keyboardType: TextInputType.number,
                      inputFormatters: const [IdrInputFormatter()],
                      decoration: const InputDecoration(
                        labelText: 'Saldo Aktual Saat Ini',
                        prefixText: 'Rp ',
                        border: OutlineInputBorder(),
                      ),
                      validator: (v) {
                        if (Money.tryParseIdrInput(v ?? '') == null) {
                          return 'Nominal tidak valid.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: noteCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Catatan (opsional)',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: saving ? null : () => Navigator.of(ctx).pop(),
                  child: const Text('Batal'),
                ),
                FilledButton(
                  onPressed: saving
                      ? null
                      : () async {
                          if (!(formKey.currentState?.validate() ?? false)) {
                            return;
                          }
                          final actual =
                              Money.tryParseIdrInput(balanceCtrl.text);
                          if (actual == null) return;
                          setDialogState(() {
                            saving = true;
                            errorMsg = null;
                          });
                          try {
                            await ref
                                .read(accountsProvider.notifier)
                                .adjustBalance(
                                  account.id,
                                  actualBalance: actual,
                                  idempotencyKey: idempotencyKey,
                                  note: noteCtrl.text,
                                );
                            ref.invalidate(transactionsProvider);
                            ref.invalidate(recentTransactionsProvider);
                            ref.invalidate(currentMonthSummaryProvider);
                            if (ctx.mounted) Navigator.of(ctx).pop();
                          } on ApiException catch (err) {
                            setDialogState(() {
                              saving = false;
                              errorMsg = err.displayMessage;
                            });
                          }
                        },
                  child: Text(saving ? 'Menyimpan...' : 'Simpan'),
                ),
              ],
            );
          },
        );
      },
    );

    balanceCtrl.dispose();
    noteCtrl.dispose();
  }

  Future<void> _toggleArchive(AccountModel account) async {
    try {
      if (account.isArchived) {
        await ref
            .read(accountsProvider.notifier)
            .updateAccount(account.id, isArchived: false);
      } else {
        await ref.read(accountsProvider.notifier).archiveAccount(account.id);
      }
      ref.invalidate(currentMonthSummaryProvider);
    } on ApiException catch (err) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(err.displayMessage)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final accountsAsync = ref.watch(accountsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Akun Keuangan'),
        actions: [
          IconButton(
            tooltip: 'Tambah Akun',
            onPressed: () => _openAccountDialog(),
            icon: const Icon(Icons.add),
          ),
        ],
      ),
      body: Column(
        children: [
          SwitchListTile(
            title: const Text('Tampilkan akun diarsipkan'),
            value: _showArchived,
            onChanged: (v) => setState(() => _showArchived = v),
          ),
          const Divider(height: 1),
          Expanded(
            child: accountsAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, _) => Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(err.toString()),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: () =>
                          ref.read(accountsProvider.notifier).refresh(),
                      child: const Text('Muat Ulang'),
                    ),
                  ],
                ),
              ),
              data: (accounts) {
                final visible = _showArchived
                    ? accounts
                    : accounts.where((a) => !a.isArchived).toList();
                if (visible.isEmpty) {
                  return const Center(
                    child: Text('Belum ada akun yang ditampilkan.'),
                  );
                }
                return RefreshIndicator(
                  onRefresh: () =>
                      ref.read(accountsProvider.notifier).refresh(),
                  child: ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: visible.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (ctx, idx) {
                      final account = visible[idx];
                      return Card(
                        child: ListTile(
                          leading: CircleAvatar(
                            child: Icon(iconForAccountType(account.type)),
                          ),
                          title: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  account.name,
                                  style: account.isArchived
                                      ? const TextStyle(
                                          decoration:
                                              TextDecoration.lineThrough,
                                        )
                                      : null,
                                ),
                              ),
                              if (account.isArchived)
                                const Padding(
                                  padding: EdgeInsets.only(left: 8),
                                  child: Chip(
                                    label: Text('Arsip'),
                                    visualDensity: VisualDensity.compact,
                                  ),
                                ),
                            ],
                          ),
                          subtitle: Text(
                            '${account.type.label} • ${Money.formatIdr(account.balance)}',
                          ),
                          trailing: PopupMenuButton<String>(
                            onSelected: (action) {
                              if (action == 'edit') {
                                _openAccountDialog(existing: account);
                              } else if (action == 'adjust') {
                                _openAdjustBalanceDialog(account);
                              } else if (action == 'archive') {
                                _toggleArchive(account);
                              }
                            },
                            itemBuilder: (_) => [
                              const PopupMenuItem(
                                value: 'edit',
                                child: Text('Ubah Nama / Tipe'),
                              ),
                              if (!account.isArchived)
                                const PopupMenuItem(
                                  value: 'adjust',
                                  child: Text('Sesuaikan Saldo'),
                                ),
                              PopupMenuItem(
                                value: 'archive',
                                child: Text(
                                  account.isArchived
                                      ? 'Aktifkan Kembali'
                                      : 'Arsipkan',
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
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
