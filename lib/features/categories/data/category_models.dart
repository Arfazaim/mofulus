import '../../../core/time/time_format.dart';

enum CategoryType {
  expense('expense', 'Pengeluaran'),
  income('income', 'Pemasukan');

  const CategoryType(this.apiValue, this.label);

  final String apiValue;
  final String label;

  static CategoryType fromApi(String raw) {
    return CategoryType.values.firstWhere(
      (e) => e.apiValue == raw,
      orElse: () => CategoryType.expense,
    );
  }
}

class CategoryModel {
  const CategoryModel({
    required this.id,
    required this.name,
    required this.type,
    required this.icon,
    required this.color,
    required this.isSystem,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String name;
  final CategoryType type;
  final String? icon;
  final String? color;
  final bool isSystem;
  final DateTime createdAt;
  final DateTime updatedAt;

  factory CategoryModel.fromJson(Map<String, dynamic> json) {
    return CategoryModel(
      id: json['id'] as String,
      name: json['name'] as String,
      type: CategoryType.fromApi(json['type'] as String),
      icon: json['icon'] as String?,
      color: json['color'] as String?,
      isSystem: json['is_system'] as bool? ?? false,
      createdAt: TimeFormat.parseApiUtc(json['created_at'] as String),
      updatedAt: TimeFormat.parseApiUtc(json['updated_at'] as String),
    );
  }
}
