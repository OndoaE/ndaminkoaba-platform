import 'package:flutter/material.dart';

import '../colors/app_colors.dart';
import '../spacing/app_spacing.dart';
import '../typography/app_typography.dart';

/// The controls fixed under a lesson: go back one, and go on.
class LessonStepBar extends StatelessWidget {
  const LessonStepBar({
    super.key,
    this.previousLabel,
    this.onPrevious,
    required this.primaryLabel,
    required this.primaryIcon,
    this.onPrimary,
    this.note,
  });

  final String? previousLabel;

  /// Null hides the previous control.
  final VoidCallback? onPrevious;

  final String primaryLabel;
  final IconData primaryIcon;

  /// Null shows the main control as unavailable; [note] should say why.
  final VoidCallback? onPrimary;
  final String? note;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.lightCream,
        border: Border(top: BorderSide(color: AppColors.divider)),
      ),
      child: SafeArea(
        top: false,
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 800),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.md,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (note != null) ...[
                    Text(
                      note!,
                      style: AppTypography.caption,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                  ],
                  // Each control is as wide as its label; if the two cannot
                  // share a line, the second moves down. Neither is cut.
                  SizedBox(
                    width: double.infinity,
                    child: Wrap(
                      alignment: onPrevious == null
                          ? WrapAlignment.center
                          : WrapAlignment.spaceBetween,
                      spacing: AppSpacing.md,
                      runSpacing: AppSpacing.sm,
                      children: [
                        if (onPrevious != null)
                          OutlinedButton.icon(
                            onPressed: onPrevious,
                            icon: const Icon(Icons.arrow_back, size: 18),
                            label: Text(previousLabel ?? ''),
                          ),
                        FilledButton.icon(
                          onPressed: onPrimary,
                          icon: Icon(primaryIcon, size: 18),
                          label: Text(primaryLabel),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
