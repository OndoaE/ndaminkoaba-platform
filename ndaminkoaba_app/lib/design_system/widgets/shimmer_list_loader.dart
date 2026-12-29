import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

import '../colors/app_colors.dart';
import '../motion/motion.dart';
import '../radius/app_radius.dart';
import '../spacing/app_spacing.dart';

/// A skeleton-card shimmer used while admin lists load, instead of a bare
/// spinner — reads as "content is coming" rather than "something is stuck".
class ShimmerListLoader extends StatelessWidget {
  const ShimmerListLoader({super.key, this.itemCount = 4, this.itemHeight = 84});

  final int itemCount;
  final double itemHeight;

  @override
  Widget build(BuildContext context) {
    final placeholders = Column(
      children: List.generate(
        itemCount,
        (index) => Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.md),
          child: Container(
            height: itemHeight,
            width: double.infinity,
            decoration: BoxDecoration(
              color: reduceMotion(context) ? AppColors.divider : Colors.white,
              borderRadius: AppRadius.large,
            ),
          ),
        ),
      ),
    );

    if (reduceMotion(context)) return placeholders;
    return Shimmer.fromColors(
      baseColor: AppColors.divider,
      highlightColor: Colors.white,
      child: placeholders,
    );
  }
}
