import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

const Map<String, IconData> kCategoryIcons = {
  'utensils': LucideIcons.utensils,
  'car': LucideIcons.car,
  'shopping-bag': LucideIcons.shoppingBag,
  'receipt': LucideIcons.receipt,
  'film': LucideIcons.film,
  'heart-pulse': LucideIcons.heartPulse,
  'graduation-cap': LucideIcons.graduationCap,
  'ellipsis': LucideIcons.ellipsis,
  'briefcase': LucideIcons.briefcase,
  'gift': LucideIcons.gift,
  'store': LucideIcons.store,
  'trending-up': LucideIcons.trendingUp,
  'sparkles': LucideIcons.sparkles,
  'plus-circle': LucideIcons.circlePlus,
  'coffee': LucideIcons.coffee,
  'house': LucideIcons.house,
  'shirt': LucideIcons.shirt,
  'plane': LucideIcons.plane,
  'wallet': LucideIcons.wallet,
  'landmark': LucideIcons.landmark,
  'banknote': LucideIcons.banknote,
  'smartphone': LucideIcons.smartphone,
};

const List<String> kCategoryColorPresets = [
  '#EF4444',
  '#F97316',
  '#EAB308',
  '#22C55E',
  '#14B8A6',
  '#0EA5E9',
  '#6366F1',
  '#EC4899',
  '#78350F',
  '#64748B',
];

IconData lucideIconFromName(String? name) {
  if (name == null) return LucideIcons.ellipsis;
  return kCategoryIcons[name] ?? LucideIcons.ellipsis;
}

Color parseHexColor(String? hex, {Color fallback = const Color(0xFF64748B)}) {
  if (hex == null) return fallback;
  final normalized = hex.trim().replaceFirst('#', '');
  if (!RegExp(r'^[0-9A-Fa-f]{6}$').hasMatch(normalized)) {
    return fallback;
  }
  return Color(int.parse('FF$normalized', radix: 16));
}
