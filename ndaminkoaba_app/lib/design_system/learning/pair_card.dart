import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';

import '../colors/app_colors.dart';
import '../markdown/nda_markdown_extensions.dart';
import '../radius/app_radius.dart';
import '../shadows/app_shadows.dart';
import '../spacing/app_spacing.dart';
import '../typography/app_typography.dart';

/// Two pieces of text that were written together on one line. The card makes no
/// claim about which language either is in: it only sets the one the author put
/// in bold larger than the other.
class PairCard extends StatefulWidget {
  const PairCard({
    super.key,
    required this.lead,
    required this.emphasis,
    this.trail = '',
    this.large = false,
    this.onTap,
  });

  final String lead;
  final String emphasis;
  final String trail;

  /// The single card of the one-at-a-time view.
  final bool large;
  final VoidCallback? onTap;

  @override
  State<PairCard> createState() => _PairCardState();
}

class _PairCardState extends State<PairCard> {
  bool _focused = false;

  Widget _text(String data, TextStyle style) => MarkdownBody(
    data: data,
    styleSheet: MarkdownStyleSheet(
      p: style,
      strong: style,
      textAlign: widget.large ? WrapAlignment.center : WrapAlignment.start,
    ),
    inlineSyntaxes: ndaMarkdownInlineSyntaxes,
    builders: ndaMarkdownBuilders,
  );

  @override
  Widget build(BuildContext context) {
    final large = widget.large;
    final content = Padding(
      padding: EdgeInsets.all(large ? AppSpacing.xxl : AppSpacing.lg),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: large
            ? CrossAxisAlignment.center
            : CrossAxisAlignment.start,
        children: [
          _text(
            widget.lead,
            AppTypography.lessonBody.copyWith(
              fontSize: large ? 19 : 15,
              height: 1.35,
              color: AppColors.textSecondary,
            ),
          ),
          SizedBox(height: large ? AppSpacing.lg : AppSpacing.sm),
          Container(width: large ? 48 : 28, height: 2, color: AppColors.gold),
          SizedBox(height: large ? AppSpacing.lg : AppSpacing.sm),
          _text(
            '${widget.emphasis}${widget.trail}',
            AppTypography.lessonBodyStrong.copyWith(
              fontSize: large ? 32 : 21,
              height: 1.35,
            ),
          ),
        ],
      ),
    );

    return MergeSemantics(
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        width: double.infinity,
        constraints: BoxConstraints(minHeight: large ? 260 : 0),
        decoration: BoxDecoration(
          color: AppColors.lightCream,
          borderRadius: AppRadius.medium,
          border: Border.all(
            color: _focused ? AppColors.primary : AppColors.divider,
            width: _focused ? 2 : 1,
          ),
          boxShadow: AppShadows.soft,
        ),
        child: Material(
          type: MaterialType.transparency,
          child: widget.onTap == null
              ? content
              : InkWell(
                  borderRadius: AppRadius.medium,
                  onTap: widget.onTap,
                  onFocusChange: (value) => setState(() => _focused = value),
                  child: content,
                ),
        ),
      ),
    );
  }
}
