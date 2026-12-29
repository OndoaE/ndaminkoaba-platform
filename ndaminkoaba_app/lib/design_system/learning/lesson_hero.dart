import 'package:flutter/material.dart';

import '../colors/app_colors.dart';
import '../gradients/app_gradients.dart';
import '../motion/motion.dart';
import '../radius/app_radius.dart';
import '../shadows/app_shadows.dart';
import '../spacing/app_spacing.dart';
import '../typography/app_typography.dart';
import '../widgets/gold_corner_pattern.dart';
import '../widgets/heritage_divider.dart';

/// The opening panel of a lesson. Everything on it is passed in from stored
/// data; whatever is missing is simply left out.
class LessonHero extends StatelessWidget {
  const LessonHero({
    super.key,
    required this.title,
    this.eyebrow,
    this.summary = '',
    this.progress,
    this.progressLabel,
    this.bookmarked = false,
    this.onBookmark,
    this.bookmarkTooltip,
    this.outlineLabel,
    this.onOutline,
  });

  final String title;
  final String? eyebrow;
  final String summary;

  /// Share of the module completed, or null when it is not known.
  final double? progress;
  final String? progressLabel;

  final bool bookmarked;

  /// Null hides the bookmark control.
  final VoidCallback? onBookmark;
  final String? bookmarkTooltip;

  final String? outlineLabel;

  /// Set when the course outline is not already on screen.
  final VoidCallback? onOutline;

  @override
  Widget build(BuildContext context) {
    final narrow = MediaQuery.sizeOf(context).width < 600;

    return Container(
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        gradient: AppGradients.hero,
        borderRadius: AppRadius.large,
        boxShadow: AppShadows.medium,
      ),
      child: Stack(
        children: [
          const Positioned.fill(
            child: GoldCornerPattern(size: 96, color: AppColors.lightGold),
          ),
          Padding(
            padding: EdgeInsets.all(narrow ? AppSpacing.lg : AppSpacing.xxl),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (eyebrow != null) ...[
                            Text(
                              eyebrow!.toUpperCase(),
                              style: AppTypography.caption.copyWith(
                                color: AppColors.lightGold,
                                fontWeight: FontWeight.w800,
                                fontSize: 12,
                                letterSpacing: 1.2,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.sm),
                          ],
                          Semantics(
                            header: true,
                            child: Text(
                              title,
                              style: AppTypography.h1.copyWith(
                                color: Colors.white,
                                fontSize: narrow ? 25 : 32,
                                height: 1.25,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (onBookmark != null)
                      IconButton(
                        onPressed: onBookmark,
                        tooltip: bookmarkTooltip,
                        color: bookmarked ? AppColors.lightGold : Colors.white,
                        icon: AnimatedSwitcher(
                          duration: motionDuration(context),
                          transitionBuilder: (child, animation) =>
                              ScaleTransition(scale: animation, child: child),
                          child: Icon(
                            bookmarked ? Icons.bookmark : Icons.bookmark_border,
                            key: ValueKey(bookmarked),
                          ),
                        ),
                      ),
                  ],
                ),
                if (summary.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    summary,
                    style: AppTypography.body.copyWith(
                      color: Colors.white.withValues(alpha: 0.9),
                      fontSize: 15,
                      height: 1.5,
                    ),
                  ),
                ],
                // A phone has no height to spare for ornament.
                if (!narrow) ...[
                  const SizedBox(height: AppSpacing.lg),
                  const HeritageDivider(color: AppColors.goldLight, width: 160),
                ],
                if (progress != null) ...[
                  SizedBox(height: narrow ? AppSpacing.md : AppSpacing.lg),
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: progress!.clamp(0, 1)),
                    duration: motionDuration(
                      context,
                      const Duration(milliseconds: 500),
                    ),
                    builder: (context, value, _) => ClipRRect(
                      borderRadius: AppRadius.circle,
                      child: LinearProgressIndicator(
                        value: value,
                        minHeight: 8,
                        semanticsLabel: progressLabel,
                        backgroundColor: Colors.white.withValues(alpha: 0.18),
                        color: AppColors.lightGold,
                      ),
                    ),
                  ),
                  if (progressLabel != null) ...[
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      progressLabel!,
                      style: AppTypography.caption.copyWith(
                        color: Colors.white.withValues(alpha: 0.9),
                      ),
                    ),
                  ],
                ],
                if (onOutline != null) ...[
                  SizedBox(height: narrow ? AppSpacing.xs : AppSpacing.md),
                  TextButton.icon(
                    onPressed: onOutline,
                    style: TextButton.styleFrom(
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.sm,
                        vertical: AppSpacing.sm,
                      ),
                    ),
                    icon: const Icon(Icons.format_list_bulleted, size: 18),
                    label: Text(outlineLabel ?? ''),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
