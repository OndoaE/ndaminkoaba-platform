import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';

import '../../../../design_system/cards/premium_card.dart';
import '../../../../design_system/colors/app_colors.dart';
import '../../../../design_system/markdown/lesson_text_format.dart';
import '../../../../design_system/markdown/lesson_text_style.dart';
import '../../../../design_system/markdown/nda_markdown_extensions.dart';
import '../../../../design_system/radius/app_radius.dart';
import '../../../../design_system/spacing/app_spacing.dart';
import '../../../../design_system/typography/app_typography.dart';
import '../../../../design_system/widgets/empty_state.dart';
import '../../../../l10n/app_localizations.dart';
import '../../domain/lesson.dart';

/// The complete lesson as stored: audio, text, pictures and conversation.
class LessonReadingView extends StatelessWidget {
  const LessonReadingView({
    super.key,
    required this.content,
    this.onPlayAudio,
    this.images = const [],
    this.conversation = const [],
    this.isFrench = false,
  });

  final String content;

  /// Null when the lesson has no recording.
  final VoidCallback? onPlayAudio;

  /// Picture and word, ready to draw.
  final List<(Widget, String)> images;
  final List<ConversationLine> conversation;
  final bool isFrench;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final narrow = MediaQuery.sizeOf(context).width < 600;
    final padding = EdgeInsets.all(narrow ? AppSpacing.lg : AppSpacing.xxl);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PremiumCard(
          padding: padding,
          color: AppColors.lightCream,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (onPlayAudio != null) ...[
                OutlinedButton.icon(
                  onPressed: onPlayAudio,
                  icon: const Icon(Icons.volume_up),
                  label: Text(l10n.lessonAudioPlayLabel),
                ),
                const SizedBox(height: AppSpacing.lg),
              ],
              if (content.trim().isEmpty)
                EmptyState(
                  icon: Icons.menu_book_outlined,
                  title: l10n.lessonNoContent,
                )
              else
                MarkdownBody(
                  data: formatLessonText(content),
                  styleSheet: lessonTextStyle(
                    wideTables: hasWideTable(content),
                  ),
                  softLineBreak: true,
                  inlineSyntaxes: ndaMarkdownInlineSyntaxes,
                  builders: ndaMarkdownBuilders,
                  onTapLink: ndaMarkdownOnTapLink,
                ),
            ],
          ),
        ),
        if (images.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.xl),
          PremiumCard(
            padding: padding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.illustratedWordsTitle, style: AppTypography.title),
                const SizedBox(height: AppSpacing.md),
                Wrap(
                  spacing: AppSpacing.md,
                  runSpacing: AppSpacing.md,
                  children: [
                    for (final (picture, word) in images)
                      SizedBox(
                        width: 140,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            ClipRRect(
                              borderRadius: AppRadius.medium,
                              child: SizedBox(
                                width: 140,
                                height: 130,
                                child: picture,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              word,
                              style: AppTypography.lessonBody.copyWith(
                                fontSize: 15,
                                height: 1.3,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
        if (conversation.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.xl),
          PremiumCard(
            padding: padding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.inConversationTitle, style: AppTypography.title),
                const SizedBox(height: AppSpacing.md),
                for (var i = 0; i < conversation.length; i++)
                  _line(conversation[i], second: i.isOdd),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _line(ConversationLine line, {required bool second}) {
    final color = second ? AppColors.goldText : AppColors.primary;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 16,
            backgroundColor: color.withValues(alpha: 0.15),
            child: Icon(Icons.person, color: color, size: 18),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm,
              ),
              decoration: BoxDecoration(
                color: second
                    ? AppColors.cardAlt
                    : AppColors.primary.withValues(alpha: 0.08),
                borderRadius: AppRadius.medium,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    line.text,
                    style: AppTypography.lessonBodyStrong.copyWith(
                      fontSize: 16,
                    ),
                  ),
                  if (isFrench && (line.frenchText ?? '').isNotEmpty)
                    Text(line.frenchText!, style: AppTypography.caption),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
