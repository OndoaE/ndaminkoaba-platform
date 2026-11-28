import 'package:flutter/material.dart';

import '../colors/app_colors.dart';

/// A thin line with a small diamond in the middle: the one ornament the
/// heritage design repeats.
class HeritageDivider extends StatelessWidget {
  const HeritageDivider({super.key, this.color = AppColors.gold, this.width});

  final Color color;
  final double? width;

  @override
  Widget build(BuildContext context) {
    final line = Expanded(
      child: Container(height: 1, color: color.withValues(alpha: 0.4)),
    );
    return ExcludeSemantics(
      child: SizedBox(
        width: width ?? double.infinity,
        child: Row(
          children: [
            line,
            const SizedBox(width: 12),
            Transform.rotate(
              angle: 0.785398,
              child: Container(width: 8, height: 8, color: color),
            ),
            const SizedBox(width: 12),
            line,
          ],
        ),
      ),
    );
  }
}
