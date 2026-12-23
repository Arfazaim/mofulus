import 'package:material_ui/material_ui.dart';

import '../../theme/app_colors.dart';

class NeoCard extends StatelessWidget {
  const NeoCard({
    super.key,
    required this.child,
    this.backgroundColor,
    this.padding = const EdgeInsets.all(16),
    this.borderRadius = 16,
    this.onTap,
  });

  final Widget child;
  final Color? backgroundColor;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    
    // In neo-brutalism, we use strong borders and offset shadow
    // The shadow color should be ink, but maybe slightly adapted in dark mode.
    final borderColor = isDark ? theme.colorScheme.outline : AppColors.ink;
    final shadowColor = isDark ? Colors.black : AppColors.ink;
    final bg = backgroundColor ?? theme.colorScheme.surface;

    Widget content = Container(
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(color: borderColor, width: 2),
        boxShadow: [
          BoxShadow(
            color: shadowColor,
            offset: const Offset(4, 4),
            blurRadius: 0,
            spreadRadius: 0,
          ),
        ],
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(borderRadius - 2), // slightly smaller for border
          child: Padding(
            padding: padding,
            child: child,
          ),
        ),
      ),
    );

    return Padding(
      // Add padding to bottom/right so shadow doesn't get clipped by parents easily
      padding: const EdgeInsets.only(bottom: 4, right: 4),
      child: content,
    );
  }
}
