import 'package:flutter/material.dart';

import '../colors/app_colors.dart';
import '../spacing/app_spacing.dart';
import '../typography/app_typography.dart';

class LogoHeader extends StatelessWidget {
  const LogoHeader({
    super.key,
    required this.title,
    required this.subtitle,
    required this.imagePath,
    this.size = 120,
  });

  final String title;
  final String subtitle;
  final String imagePath;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // The artwork is a round medallion on a dark square; show the circle.
        ClipOval(
          child: Image.asset(
            imagePath,
            height: size,
            width: size,
            fit: BoxFit.cover,
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        Text(
          title,
          textAlign: TextAlign.center,
          style: AppTypography.h1.copyWith(
            color: AppColors.primary,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          subtitle,
          textAlign: TextAlign.center,
          style: AppTypography.caption.copyWith(
            color: AppColors.goldText,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}