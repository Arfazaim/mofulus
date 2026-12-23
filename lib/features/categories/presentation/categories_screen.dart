import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/network/api_exception.dart';
import '../application/categories_notifier.dart';
import '../data/category_icons.dart';
import '../data/category_models.dart';

class CategoriesScreen extends ConsumerStatefulWidget {
  const CategoriesScreen({super.key});

  @override
  ConsumerState<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends ConsumerState<CategoriesScreen> {
  CategoryType _selectedType = CategoryType.expense;

  Future<void> _openCategoryDialog({CategoryModel? existing}) async {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    var type = existing?.type ?? _selectedType;
    var selectedIcon = existing?.icon ?? 'coffee';
    var selectedColor = existing?.color ?? kCategoryColorPresets.first;
    final hexCtrl = TextEditingController(text: selectedColor);
    final formKey = GlobalKey<FormState>();
    String? errorMsg;
    var saving = false;

    await showDialog<void>(
      context: context,
      builder: (dialogCtx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            return AlertDialog(
              title: Text(
                existing == null ? 'Tambah Kategori' : 'Ubah Kategori',
              ),
              content: SizedBox(
                width: 360,
                child: SingleChildScrollView(
                  child: Form(
                    key: formKey,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (errorMsg != null) ...[
                          Text(
                            errorMsg!,
                            style: TextStyle(
                              color: Theme.of(ctx).colorScheme.error,
                            ),
                          ),
                          const SizedBox(height: 8),
                        ],
                        TextFormField(
                          controller: nameCtrl,
                          textCapitalization: TextCapitalization.words,
                          decoration: const InputDecoration(
                            labelText: 'Nama Kategori',
                            border: OutlineInputBorder(),
                          ),
                          validator: (v) {
                            final trimmed = v?.trim() ?? '';
                            if (trimmed.isEmpty) return 'Nama wajib diisi.';
                            if (trimmed.length > 60) {
                              return 'Maksimal 60 karakter.';
                            }
                            return null;
                          },
                        ),
                        if (existing == null) ...[
                          const SizedBox(height: 12),
                          SegmentedButton<CategoryType>(
                            segments: CategoryType.values
                                .map(
                                  (t) => ButtonSegment<CategoryType>(
                                    value: t,
                                    label: Text(t.label),
                                  ),
                                )
                                .toList(growable: false),
                            selected: {type},
                            onSelectionChanged: (s) {
                              if (s.isNotEmpty) {
                                setDialogState(() => type = s.first);
                              }
                            },
                          ),
                        ],
                        const SizedBox(height: 12),
                        Text(
                          'Warna (#RRGGBB)',
                          style: Theme.of(ctx).textTheme.labelMedium,
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: kCategoryColorPresets.map((hex) {
                            final isSelected =
                                selectedColor.toUpperCase() == hex;
                            return InkWell(
                              onTap: () {
                                setDialogState(() {
                                  selectedColor = hex;
                                  hexCtrl.text = hex;
                                });
                              },
                              borderRadius: BorderRadius.circular(20),
                              child: Container(
                                width: 32,
                                height: 32,
                                decoration: BoxDecoration(
                                  color: parseHexColor(hex),
                                  shape: BoxShape.circle,
                                  border: isSelected
                                      ? Border.all(
                                          color: Theme.of(ctx)
                                              .colorScheme
                                              .onSurface,
                                          width: 2.5,
                                        )
                                      : null,
                                ),
                              ),
                            );
                          }).toList(growable: false),
                        ),
                        const SizedBox(height: 10),
                        TextFormField(
                          controller: hexCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Kode Hex',
                            border: OutlineInputBorder(),
                          ),
                          onChanged: (v) {
                            if (RegExp(r'^#[0-9A-Fa-f]{6}$').hasMatch(v)) {
                              setDialogState(() => selectedColor = v);
                            }
                          },
                          validator: (v) {
                            if (!RegExp(r'^#[0-9A-Fa-f]{6}$')
                                .hasMatch((v ?? '').trim())) {
                              return 'Format harus #RRGGBB.';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Ikon',
                          style: Theme.of(ctx).textTheme.labelMedium,
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: kCategoryIcons.entries.map((entry) {
                            final active = selectedIcon == entry.key;
                            return ChoiceChip(
                              label: Icon(entry.value, size: 18),
                              selected: active,
                              onSelected: (_) => setDialogState(
                                () => selectedIcon = entry.key,
                              ),
                            );
                          }).toList(growable: false),
                        ),
                      ],
                    ),
                  ),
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
                                ref.read(categoriesProvider.notifier);
                            final hex = hexCtrl.text.trim();
                            if (existing == null) {
                              await notifier.createCategory(
                                name: nameCtrl.text,
                                type: type,
                                icon: selectedIcon,
                                color: hex,
                              );
                            } else {
                              await notifier.updateCategory(
                                existing.id,
                                name: nameCtrl.text,
                                icon: selectedIcon,
                                color: hex,
                              );
                            }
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
    hexCtrl.dispose();
  }

  Future<void> _deleteCategory(CategoryModel cat) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Kategori?'),
        content: Text('Kategori "${cat.name}" akan dihapus permanen.'),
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

    try {
      await ref.read(categoriesProvider.notifier).deleteCategory(cat.id);
    } on ApiException catch (err) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(err.displayMessage)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final categoriesAsync = ref.watch(categoriesProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Kategori'),
        actions: [
          IconButton(
            tooltip: 'Tambah Kategori',
            onPressed: () => _openCategoryDialog(),
            icon: const Icon(Icons.add),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: SegmentedButton<CategoryType>(
              segments: CategoryType.values
                  .map(
                    (t) => ButtonSegment<CategoryType>(
                      value: t,
                      label: Text(t.label),
                    ),
                  )
                  .toList(growable: false),
              selected: {_selectedType},
              onSelectionChanged: (s) {
                if (s.isNotEmpty) {
                  setState(() => _selectedType = s.first);
                }
              },
            ),
          ),
          Expanded(
            child: categoriesAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, _) => Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(err.toString()),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: () =>
                          ref.read(categoriesProvider.notifier).refresh(),
                      child: const Text('Muat Ulang'),
                    ),
                  ],
                ),
              ),
              data: (items) {
                final filtered = items
                    .where((c) => c.type == _selectedType)
                    .toList(growable: false);
                if (filtered.isEmpty) {
                  return const Center(child: Text('Belum ada kategori.'));
                }
                return RefreshIndicator(
                  onRefresh: () =>
                      ref.read(categoriesProvider.notifier).refresh(),
                  child: ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: filtered.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (ctx, idx) {
                      final cat = filtered[idx];
                      final color = parseHexColor(cat.color);
                      return Card(
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: color.withValues(alpha: 0.16),
                            foregroundColor: color,
                            child: Icon(lucideIconFromName(cat.icon)),
                          ),
                          title: Text(cat.name),
                          trailing: cat.isSystem
                              ? const Chip(
                                  label: Text('Bawaan'),
                                  visualDensity: VisualDensity.compact,
                                )
                              : PopupMenuButton<String>(
                                  onSelected: (action) {
                                    if (action == 'edit') {
                                      _openCategoryDialog(existing: cat);
                                    } else if (action == 'delete') {
                                      _deleteCategory(cat);
                                    }
                                  },
                                  itemBuilder: (_) => const [
                                    PopupMenuItem(
                                      value: 'edit',
                                      child: Text('Ubah'),
                                    ),
                                    PopupMenuItem(
                                      value: 'delete',
                                      child: Text('Hapus'),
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
