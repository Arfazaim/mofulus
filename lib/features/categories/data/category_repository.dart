import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/network/dio_provider.dart';
import 'category_models.dart';

class CategoryRepository {
  const CategoryRepository(this._dio);

  final Dio _dio;

  Future<List<CategoryModel>> listCategories({CategoryType? type}) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/categories',
        queryParameters: {
          if (type != null) 'type': type.apiValue,
        },
      );
      final items = response.data!['data'] as List<dynamic>;
      return items
          .whereType<Map<String, dynamic>>()
          .map(CategoryModel.fromJson)
          .toList(growable: false);
    } on DioException catch (err) {
      throw ApiException.fromDio(err);
    }
  }

  Future<CategoryModel> createCategory({
    required String name,
    required CategoryType type,
    String? icon,
    String? color,
  }) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/categories',
        data: {
          'name': name.trim(),
          'type': type.apiValue,
          'icon': ?icon,
          'color': ?color,
        },
      );
      return CategoryModel.fromJson(
        response.data!['data'] as Map<String, dynamic>,
      );
    } on DioException catch (err) {
      throw ApiException.fromDio(err);
    }
  }

  Future<CategoryModel> updateCategory(
    String id, {
    String? name,
    String? icon,
    String? color,
  }) async {
    try {
      final response = await _dio.patch<Map<String, dynamic>>(
        '/categories/$id',
        data: {
          if (name != null) 'name': name.trim(),
          'icon': ?icon,
          'color': ?color,
        },
      );
      return CategoryModel.fromJson(
        response.data!['data'] as Map<String, dynamic>,
      );
    } on DioException catch (err) {
      throw ApiException.fromDio(err);
    }
  }

  Future<void> deleteCategory(String id) async {
    try {
      await _dio.delete<Map<String, dynamic>>('/categories/$id');
    } on DioException catch (err) {
      throw ApiException.fromDio(err);
    }
  }
}

final categoryRepositoryProvider = Provider<CategoryRepository>((ref) {
  return CategoryRepository(ref.watch(apiDioProvider));
});
