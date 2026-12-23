import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/network/api_exception.dart';
import '../application/auth_session_notifier.dart';
import '../data/auth_repository.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  final _nameCtrl = TextEditingController();
  final _currPwdCtrl = TextEditingController();
  final _newPwdCtrl = TextEditingController();

  bool _isSavingName = false;
  bool _isSavingPwd = false;
  bool _isDeleting = false;

  @override
  void initState() {
    super.initState();
    final user = ref.read(authSessionProvider).user;
    if (user != null) {
      _nameCtrl.text = user.name;
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _currPwdCtrl.dispose();
    _newPwdCtrl.dispose();
    super.dispose();
  }

  Future<void> _updateName() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) return;

    setState(() => _isSavingName = true);
    try {
      final updated = await ref.read(authRepositoryProvider).updateMe(name: name);
      ref.read(authSessionProvider.notifier).updateUser(updated);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Nama berhasil diperbarui')),
        );
      }
    } on ApiException catch (err) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(err.displayMessage)),
        );
      }
    } finally {
      if (mounted) setState(() => _isSavingName = false);
    }
  }

  Future<void> _changePassword() async {
    final curr = _currPwdCtrl.text;
    final newP = _newPwdCtrl.text;
    if (curr.isEmpty || newP.length < 8) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Password minimal 8 karakter')),
      );
      return;
    }

    setState(() => _isSavingPwd = true);
    try {
      await ref.read(authRepositoryProvider).changePassword(
            currentPassword: curr,
            newPassword: newP,
          );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Password berhasil diubah. Silakan login kembali.')),
        );
        ref.read(authSessionProvider.notifier).logout();
      }
    } on ApiException catch (err) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(err.displayMessage)),
        );
      }
    } finally {
      if (mounted) setState(() => _isSavingPwd = false);
    }
  }

  void _confirmDelete() {
    final theme = Theme.of(context);
    showDialog<void>(
      context: context,
      builder: (ctx) {
        final ctrl = TextEditingController();
        return AlertDialog(
          title: const Text('Hapus Akun Permanen?'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Seluruh data transaksi dan akun akan dihapus permanen. Aksi ini tidak dapat dibatalkan.'),
              const SizedBox(height: 16),
              const Text('Ketik "HAPUS" untuk konfirmasi:'),
              const SizedBox(height: 8),
              TextField(controller: ctrl, decoration: const InputDecoration(border: OutlineInputBorder())),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Batal'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: theme.colorScheme.error),
              onPressed: () async {
                if (ctrl.text != 'HAPUS') return;
                Navigator.pop(ctx);
                setState(() => _isDeleting = true);
                try {
                  await ref.read(authRepositoryProvider).deleteAccount();
                  ref.read(authSessionProvider.notifier).logout();
                } on ApiException catch (err) {
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err.displayMessage)));
                    setState(() => _isDeleting = false);
                  }
                }
              },
              child: const Text('Hapus Permanen'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final user = ref.watch(authSessionProvider).user;

    return Scaffold(
      appBar: AppBar(title: const Text('Profil & Privasi')),
      body: _isDeleting
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                const Text('Email', style: TextStyle(fontWeight: FontWeight.bold)),
                Text(user?.email ?? '-', style: theme.textTheme.bodyLarge),
                const SizedBox(height: 16),
                const Text('Ubah Nama', style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _nameCtrl,
                        decoration: const InputDecoration(border: OutlineInputBorder(), isDense: true),
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      onPressed: _isSavingName ? null : _updateName,
                      child: _isSavingName ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)) : const Text('Simpan'),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                const Divider(),
                const SizedBox(height: 16),
                const Text('Ubah Password', style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                TextField(
                  controller: _currPwdCtrl,
                  obscureText: true,
                  decoration: const InputDecoration(labelText: 'Password Saat Ini', border: OutlineInputBorder(), isDense: true),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _newPwdCtrl,
                  obscureText: true,
                  decoration: const InputDecoration(labelText: 'Password Baru', border: OutlineInputBorder(), isDense: true),
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerRight,
                  child: FilledButton(
                    onPressed: _isSavingPwd ? null : _changePassword,
                    child: _isSavingPwd ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)) : const Text('Ubah Password'),
                  ),
                ),
                const SizedBox(height: 24),
                const Divider(),
                const SizedBox(height: 16),
                OutlinedButton.icon(
                  onPressed: () => ref.read(authSessionProvider.notifier).logout(),
                  icon: const Icon(Icons.logout),
                  label: const Text('Keluar (Logout)'),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(foregroundColor: theme.colorScheme.error),
                  onPressed: _confirmDelete,
                  icon: const Icon(Icons.delete_forever),
                  label: const Text('Hapus Akun & Data'),
                ),
              ],
            ),
    );
  }
}
