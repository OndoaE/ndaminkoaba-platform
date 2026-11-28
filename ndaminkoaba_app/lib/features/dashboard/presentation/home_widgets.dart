import 'package:flutter/material.dart';

import '../../../design_system/colors/app_colors.dart';
import '../../../design_system/typography/app_typography.dart';
import '../../../design_system/widgets/heritage_divider.dart';

const _soft = Color(0xFFC9D6CF);

BoxDecoration _cardDecoration() => BoxDecoration(
  color: AppColors.lightCream,
  borderRadius: BorderRadius.circular(22),
  border: Border.all(color: AppColors.divider),
);

/// The one main action of the home screen.
class NextStepCard extends StatelessWidget {
  const NextStepCard({
    super.key,
    required this.kicker,
    required this.title,
    required this.details,
    required this.buttonLabel,
    required this.onPressed,
    this.progress,
    this.progressLabel,
    this.streak,
  });

  final String kicker;
  final String title;
  final List<String> details;
  final String buttonLabel;
  final VoidCallback onPressed;
  final double? progress;
  final String? progressLabel;
  final Widget? streak;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: AppColors.deep,
        borderRadius: BorderRadius.circular(26),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  kicker,
                  style: AppTypography.caption.copyWith(
                    color: AppColors.goldLight,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.4,
                    fontSize: 12,
                  ),
                ),
              ),
              if (streak != null) streak!,
            ],
          ),
          const SizedBox(height: 10),
          Text(
            title,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.h2.copyWith(
              color: AppColors.background,
              fontSize: 26,
            ),
          ),
          const SizedBox(height: 8),
          for (final line in details)
            Text(
              line,
              style: AppTypography.caption.copyWith(color: _soft, fontSize: 14),
            ),
          if (progress != null) ...[
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 6,
                      backgroundColor: AppColors.deepRaised,
                      color: AppColors.goldLight,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  progressLabel ?? '',
                  style: AppTypography.caption.copyWith(color: _soft),
                ),
              ],
            ),
          ],
          const SizedBox(height: 18),
          const HeritageDivider(color: AppColors.goldLight),
          const SizedBox(height: 18),
          SizedBox(
            height: 54,
            child: FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.goldLight,
                foregroundColor: AppColors.deep,
              ),
              onPressed: onPressed,
              child: Text(
                buttonLabel,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class TodaysWordsCard extends StatelessWidget {
  const TodaysWordsCard({
    super.key,
    required this.title,
    required this.words,
    required this.buttonLabel,
    required this.onPressed,
  });

  final String title;
  final List<String> words;
  final String buttonLabel;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: AppTypography.caption),
          const SizedBox(height: 10),
          Wrap(
            spacing: 18,
            runSpacing: 6,
            children: [
              for (final word in words)
                Text(
                  word,
                  style: AppTypography.h2.copyWith(
                    color: AppColors.deep,
                    fontSize: 22,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          OutlinedButton(onPressed: onPressed, child: Text(buttonLabel)),
        ],
      ),
    );
  }
}

/// The lessons of the current module as a row of steps.
class LearningPath extends StatelessWidget {
  const LearningPath({
    super.key,
    required this.title,
    required this.subtitle,
    required this.countLabel,
    required this.steps,
    required this.onTap,
  });

  /// Beyond this many lessons the separate steps become too thin to read.
  static const _maxSegments = 14;

  final String title;
  final String subtitle;
  final String countLabel;
  final List<bool> steps;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final next = steps.indexOf(false);
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          HomeHeading(title: title, subtitle: subtitle),
          const SizedBox(height: 12),
          if (steps.length <= _maxSegments)
            ExcludeSemantics(
              child: Row(
                children: [
                  for (var i = 0; i < steps.length; i++) ...[
                    if (i > 0) const SizedBox(width: 6),
                    Expanded(
                      child: Container(
                        height: 10,
                        decoration: BoxDecoration(
                          color: steps[i]
                              ? AppColors.primary
                              : i == next
                              ? AppColors.gold
                              : AppColors.divider,
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            )
          else
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: LinearProgressIndicator(
                value: steps.where((done) => done).length / steps.length,
                minHeight: 10,
              ),
            ),
          const SizedBox(height: 8),
          Text(countLabel, style: AppTypography.caption),
        ],
      ),
    );
  }
}

class HomeHeading extends StatelessWidget {
  const HomeHeading({super.key, required this.title, this.subtitle});

  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: AppTypography.h2.copyWith(color: AppColors.deep, fontSize: 20),
        ),
        if (subtitle != null) Text(subtitle!, style: AppTypography.caption),
      ],
    );
  }
}

class WordOfDayCard extends StatelessWidget {
  const WordOfDayCard({super.key, required this.word, required this.meaning});

  final String word;
  final String meaning;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            word,
            style: AppTypography.h2.copyWith(color: AppColors.primary),
          ),
          const SizedBox(height: 4),
          Text(meaning, style: AppTypography.caption.copyWith(fontSize: 14)),
        ],
      ),
    );
  }
}

class ExploreItem {
  const ExploreItem({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
}

/// The other parts of the app, kept one tap away but quieter than the lesson.
class ExploreGrid extends StatelessWidget {
  const ExploreGrid({super.key, required this.items});

  final List<ExploreItem> items;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 600 ? 4 : 2;
        final width = (constraints.maxWidth - (columns - 1) * 12) / columns;
        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            for (final item in items)
              SizedBox(
                width: width,
                child: Material(
                  color: AppColors.lightCream,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                    side: const BorderSide(color: AppColors.divider),
                  ),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onTap: item.onTap,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          Icon(item.icon, color: AppColors.primary),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              item.label,
                              style: AppTypography.body.copyWith(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class TutorRow extends StatelessWidget {
  const TutorRow({
    super.key,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.lightCream,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: AppColors.divider),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              ClipOval(
                child: Image.asset(
                  'assets/icons/nnanga_ai_icon_circle.png',
                  width: 44,
                  height: 44,
                  fit: BoxFit.cover,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: AppTypography.body.copyWith(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(subtitle, style: AppTypography.caption),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: AppColors.textSecondary),
            ],
          ),
        ),
      ),
    );
  }
}
