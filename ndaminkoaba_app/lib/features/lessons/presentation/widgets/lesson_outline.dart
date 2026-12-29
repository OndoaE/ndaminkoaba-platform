import 'package:flutter/material.dart';

import '../../../../core/locale/localized_text.dart';
import '../../../../design_system/colors/app_colors.dart';
import '../../../../design_system/spacing/app_spacing.dart';
import '../../../../design_system/typography/app_typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../courses/domain/lesson_order.dart';
import '../../../courses/domain/models/course_detail.dart';

/// The modules and lessons of the course, with the current one marked.
class LessonOutline extends StatelessWidget {
  const LessonOutline({
    super.key,
    required this.course,
    required this.currentLessonId,
    required this.completed,
    required this.isFrench,
    required this.onSelect,
  });

  final CourseDetail course;
  final String currentLessonId;

  /// Finished lessons, or null when progress is not known (signed out, offline
  /// or the request failed). Then only the current and earlier lessons open.
  final Set<String>? completed;
  final bool isFrench;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final ordered = lessonsInCourseOrder(course).map((l) => l.id).toList();
    final current = ordered.indexOf(currentLessonId);
    final locked = completed == null
        ? const <String>{}
        : lockedLessonIds(course, completed!);
    final modules = [...course.modules]
      ..sort((a, b) => a.orderNumber.compareTo(b.orderNumber));

    return Material(
      color: AppColors.lightCream,
      child: ListView(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: Semantics(
              header: true,
              child: Text(
                l10n.lessonOutlineTitle,
                style: AppTypography.title.copyWith(color: AppColors.primary),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          for (final module in modules)
            ExpansionTile(
              key: PageStorageKey(module.id),
              initiallyExpanded: module.lessons.any(
                (l) => l.id == currentLessonId,
              ),
              shape: const Border(),
              title: Text(
                localizedText(module.title, module.frenchTitle, isFrench),
                style: AppTypography.body.copyWith(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
              children: [
                for (final lesson in lessonsInModuleOrder(module))
                  _tile(
                    context,
                    lesson,
                    isCurrent: lesson.id == currentLessonId,
                    isLocked: locked.contains(lesson.id),
                    isDone: completed?.contains(lesson.id) ?? false,
                    // With unknown progress, never open a later lesson.
                    notYetKnown:
                        completed == null &&
                        ordered.indexOf(lesson.id) > current,
                  ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _tile(
    BuildContext context,
    CourseDetailLesson lesson, {
    required bool isCurrent,
    required bool isLocked,
    required bool isDone,
    required bool notYetKnown,
  }) {
    final l10n = AppLocalizations.of(context);
    final closed = !isCurrent && (isLocked || notYetKnown);
    final (icon, color, state) = isCurrent
        ? (
            Icons.play_circle_filled,
            AppColors.goldText,
            l10n.lessonCurrentState,
          )
        : isLocked
        ? (Icons.lock_outline, AppColors.textSecondary, l10n.lessonLockedState)
        : isDone
        ? (Icons.check_circle, AppColors.success, l10n.lessonDoneState)
        : (Icons.circle_outlined, AppColors.textSecondary, null);

    return ListTile(
      dense: true,
      selected: isCurrent,
      selectedTileColor: AppColors.cardAlt,
      leading: Icon(icon, size: 20, color: color, semanticLabel: state),
      title: Text(
        localizedText(lesson.title, lesson.frenchTitle, isFrench),
        style: AppTypography.body.copyWith(
          fontSize: 14,
          fontWeight: isCurrent ? FontWeight.w700 : FontWeight.w400,
          color: closed ? AppColors.textSecondary : AppColors.textPrimary,
        ),
      ),
      onTap: isCurrent || notYetKnown
          ? null
          : isLocked
          ? () => ScaffoldMessenger.of(
              context,
            ).showSnackBar(SnackBar(content: Text(l10n.lessonLockedMessage)))
          : () => onSelect(lesson.id),
    );
  }
}
