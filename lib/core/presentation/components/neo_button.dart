import 'package:material_ui/material_ui.dart';

import '../../theme/app_colors.dart';

class NeoButton extends StatefulWidget {
  const NeoButton({
    super.key,
    required this.child,
    required this.onPressed,
    this.backgroundColor,
    this.foregroundColor,
    this.isFullWidth = false,
  });

  final Widget child;
  final VoidCallback? onPressed;
  final Color? backgroundColor;
  final Color? foregroundColor;
  final bool isFullWidth;

  @override
  State<NeoButton> createState() => _NeoButtonState();
}

class _NeoButtonState extends State<NeoButton> {
  bool _isPressed = false;

  void _onTapDown(TapDownDetails details) {
    if (widget.onPressed != null) setState(() => _isPressed = true);
  }

  void _onTapUp(TapUpDetails details) {
    if (widget.onPressed != null) {
      setState(() => _isPressed = false);
      widget.onPressed!();
    }
  }

  void _onTapCancel() {
    if (widget.onPressed != null) setState(() => _isPressed = false);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    
    final disabled = widget.onPressed == null;
    final bg = disabled 
        ? theme.colorScheme.surfaceContainerHighest 
        : (widget.backgroundColor ?? theme.colorScheme.primaryContainer);
    final fg = disabled 
        ? theme.colorScheme.onSurfaceVariant 
        : (widget.foregroundColor ?? theme.colorScheme.onPrimaryContainer);
        
    final borderColor = isDark ? theme.colorScheme.outline : AppColors.ink;
    final shadowColor = isDark ? Colors.black : AppColors.ink;

    final offset = _isPressed ? const Offset(1, 1) : const Offset(3, 3);
    final translate = _isPressed ? const Offset(2, 2) : Offset.zero;

    Widget buttonContent = AnimatedContainer(
      duration: const Duration(milliseconds: 100),
      curve: Curves.easeOut,
      transform: Matrix4.translationValues(translate.dx, translate.dy, 0),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borderColor, width: 2),
        boxShadow: disabled ? null : [
          BoxShadow(
            color: shadowColor,
            offset: offset,
            blurRadius: 0,
            spreadRadius: 0,
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
      child: DefaultTextStyle(
        style: theme.textTheme.labelLarge!.copyWith(color: fg),
        child: IconTheme(
          data: IconThemeData(color: fg, size: 20),
          child: Center(
            widthFactor: widget.isFullWidth ? null : 1.0,
            child: widget.child,
          ),
        ),
      ),
    );

    return GestureDetector(
      onTapDown: disabled ? null : _onTapDown,
      onTapUp: disabled ? null : _onTapUp,
      onTapCancel: disabled ? null : _onTapCancel,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 3, right: 3),
        child: buttonContent,
      ),
    );
  }
}
