import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/application/auth_session_notifier.dart';
import '../data/category_models.dart';
import '../data/category_repository.dart';

class CategoriesNotifier extends AsyncNotifier<List<CategoryModel>> {
  @override
  Future<List<CategoryModel>> build() async {
    final userId = ref.watch(authSessionProvider.select((s) => s.user?.id));
    if (userId == null) return const [];
    return ref.read(categoryRepositoryProvider).listCategories();
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref.read(categoryRepositoryProvider).listCategories(),
    );
  }

  Future<CategoryModel> createCategory({
    required String name,
    required CategoryType type,
    String? icon,
    String? color,
  }) async {
    final created = await ref.read(categoryRepositoryProvider).createCategory(
          name: name,
          type: type,
          icon: icon,
          color: color,
        );
    final current = state.value ?? const [];
    state = AsyncData([...current, created]);
    return created;
  }

  Future<CategoryModel> updateCategory(
    String id, {
    String? name,
    String? icon,
    String? color,
  }) async {
    final updated = await ref.read(categoryRepositoryProvider).updateCategory(
          id,
          name: name,
          icon: icon,
          color: color,
        );
    final current = state.value ?? const [];
    state = AsyncData([
      for (final item in current)
        if (item.id == updated.id) updated else item,
    ]);
    return updated;
  }

  Future<void> deleteCategory(String id) async {
    await ref.read(categoryRepositoryProvider).deleteCategory(id);
    final current = state.value ?? const [];
    state = AsyncData(
      current.where((c) => c.id != id).toList(growable: false),
    );
  }
}

final categoriesProvider =
    AsyncNotifierProvider<CategoriesNotifier, List<CategoryModel>>(
  CategoriesNotifier.new,
);
