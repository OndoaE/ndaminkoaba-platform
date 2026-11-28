import 'package:flutter/material.dart';

import '../../../design_system/colors/app_colors.dart';
import '../../../design_system/typography/app_typography.dart';
import '../../../design_system/widgets/heritage_divider.dart';

class PracticeStyles {
  PracticeStyles._();

  static final heading = AppTypography.h2.copyWith(
    color: AppColors.deep,
    height: 1.3,
  );

  static final kicker = AppTypography.caption.copyWith(
    color: AppColors.goldText,
    fontWeight: FontWeight.w700,
    letterSpacing: 1.4,
    fontSize: 12,
  );
}

class PracticeTopBar extends StatelessWidget {
  const PracticeTopBar({
    super.key,
    required this.step,
    required this.steps,
    required this.closeLabel,
    required this.onClose,
  });

  final int step;
  final int steps;
  final String closeLabel;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 12, 22, 8),
      child: Row(
        children: [
          IconButton(
            tooltip: closeLabel,
            icon: const Icon(Icons.close),
            onPressed: onClose,
          ),
          const SizedBox(width: 6),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                // The bar is only full on the completion screen.
                value: step / (steps + 1),
                minHeight: 6,
                backgroundColor: AppColors.divider,
                color: AppColors.gold,
                semanticsLabel: '$step / $steps',
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class PracticeWordCard extends StatelessWidget {
  const PracticeWordCard({
    super.key,
    required this.word,
    this.meaning,
    this.compact = false,
  });

  final String word;
  final String? meaning;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: 20,
        vertical: compact ? 24 : 40,
      ),
      decoration: BoxDecoration(
        color: AppColors.lightCream,
        border: Border.all(color: AppColors.divider),
        borderRadius: BorderRadius.circular(28),
      ),
      child: Column(
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              word,
              style: AppTypography.display.copyWith(
                color: AppColors.deep,
                fontSize: compact ? 38 : 46,
              ),
            ),
          ),
          if (meaning != null) ...[
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 18),
              child: HeritageDivider(width: 120),
            ),
            Text(
              meaning!,
              textAlign: TextAlign.center,
              style: AppTypography.body.copyWith(fontSize: 21),
            ),
          ],
        ],
      ),
    );
  }
}

class PracticePlayButton extends StatelessWidget {
  const PracticePlayButton({
    super.key,
    required this.label,
    required this.onPressed,
  });

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton.filled(
      tooltip: label,
      onPressed: onPressed,
      iconSize: 34,
      style: IconButton.styleFrom(
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.background,
        minimumSize: const Size(78, 78),
      ),
      icon: const Icon(Icons.volume_up_outlined),
    );
  }
}

enum AnswerState { idle, selected, right, wrong }

class PracticeAnswerButton extends StatelessWidget {
  const PracticeAnswerButton({
    super.key,
    required this.label,
    required this.state,
    required this.onPressed,
    this.isWord = false,
    this.centered = false,
  });

  final String label;
  final AnswerState state;
  final VoidCallback? onPressed;
  final bool isWord;
  final bool centered;

  @override
  Widget build(BuildContext context) {
    final (fill, line, width) = switch (state) {
      AnswerState.idle => (AppColors.lightCream, const Color(0xFFD9CDAE), 1.5),
      AnswerState.selected => (const Color(0xFFEAF3EC), AppColors.primary, 2.5),
      AnswerState.right => (const Color(0xFFDCEFE0), AppColors.primary, 2.5),
      AnswerState.wrong => (const Color(0xFFFBEBDD), AppColors.wrong, 2.5),
    };
    // A symbol as well as a colour, so the result does not rely on colour.
    final icon = switch (state) {
      AnswerState.right => Icons.check,
      AnswerState.wrong => Icons.close,
      _ => null,
    };

    return Semantics(
      button: true,
      selected: state == AnswerState.selected,
      child: Material(
        color: fill,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: line, width: width),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onPressed,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 60),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                mainAxisAlignment: centered
                    ? MainAxisAlignment.center
                    : MainAxisAlignment.start,
                children: [
                  Flexible(
                    child: Text(
                      label,
                      textAlign: centered ? TextAlign.center : TextAlign.start,
                      style: isWord
                          ? AppTypography.h2.copyWith(
                              fontSize: 21,
                              fontWeight: FontWeight.w500,
                            )
                          : AppTypography.body.copyWith(fontSize: 17),
                    ),
                  ),
                  if (icon != null) ...[
                    const SizedBox(width: 8),
                    Icon(
                      icon,
                      size: 20,
                      color: state == AnswerState.right
                          ? AppColors.primary
                          : AppColors.wrong,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class PracticeNote extends StatelessWidget {
  const PracticeNote(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: Padding(
        padding: const EdgeInsets.only(top: 10),
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: AppTypography.caption.copyWith(
            color: AppColors.wrong,
            fontSize: 14,
          ),
        ),
      ),
    );
  }
}

class PracticeBottomButton extends StatelessWidget {
  const PracticeBottomButton({
    super.key,
    required this.label,
    required this.onPressed,
  });

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 8, 22, 20),
        child: SizedBox(
          width: double.infinity,
          height: 54,
          child: FilledButton(
            onPressed: onPressed,
            child: Text(label, style: _buttonText),
          ),
        ),
      ),
    );
  }
}

const _buttonText = TextStyle(fontSize: 16, fontWeight: FontWeight.w700);

class PracticeFeedback extends StatelessWidget {
  const PracticeFeedback({
    super.key,
    required this.good,
    required this.title,
    required this.message,
    required this.buttonLabel,
    required this.onContinue,
  });

  final bool good;
  final String title;
  final String message;
  final String buttonLabel;
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          color: good ? AppColors.primary : const Color(0xFF7A3410),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 18, 22, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  title,
                  style: AppTypography.h2.copyWith(
                    color: Colors.white,
                    fontSize: 22,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  message,
                  style: AppTypography.body.copyWith(
                    color: Colors.white,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  height: 52,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.background,
                      foregroundColor: AppColors.deep,
                    ),
                    onPressed: onContinue,
                    child: Text(buttonLabel, style: _buttonText),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class PracticeComplete extends StatelessWidget {
  const PracticeComplete({
    super.key,
    required this.nnangaMessage,
    required this.kicker,
    required this.title,
    required this.words,
    required this.score,
    required this.note,
    required this.againLabel,
    required this.doneLabel,
    required this.onAgain,
    required this.onDone,
  });

  final String nnangaMessage;
  final String kicker;
  final String title;
  final List<(String, String)> words;
  final String score;
  final String note;
  final String againLabel;
  final String doneLabel;
  final VoidCallback onAgain;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    const soft = Color(0xFFC9D6CF);
    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(22, 28, 22, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(2),
                      decoration: const BoxDecoration(
                        color: AppColors.goldLight,
                        shape: BoxShape.circle,
                      ),
                      child: ClipOval(
                        child: Image.asset(
                          'assets/icons/nnanga_ai_icon_circle.png',
                          width: 54,
                          height: 54,
                          fit: BoxFit.cover,
                          semanticLabel: 'Nnanga',
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: const BoxDecoration(
                          color: AppColors.deepRaised,
                          borderRadius: BorderRadius.only(
                            topRight: Radius.circular(18),
                            bottomLeft: Radius.circular(18),
                            bottomRight: Radius.circular(18),
                          ),
                        ),
                        child: Text(
                          nnangaMessage,
                          style: AppTypography.body.copyWith(
                            color: Colors.white,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 32),
                Text(
                  kicker,
                  style: PracticeStyles.kicker.copyWith(
                    color: AppColors.goldLight,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  title,
                  style: AppTypography.h1.copyWith(color: AppColors.background),
                ),
                const SizedBox(height: 22),
                const HeritageDivider(color: AppColors.goldLight),
                const SizedBox(height: 22),
                for (final (word, meaning) in words)
                  Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 14,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.deepRaised,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            word,
                            style: AppTypography.h2.copyWith(
                              color: Colors.white,
                              fontSize: 21,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Flexible(
                          child: Text(
                            meaning,
                            textAlign: TextAlign.end,
                            style: AppTypography.caption.copyWith(
                              color: soft,
                              fontSize: 15,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 8),
                Text(
                  score,
                  textAlign: TextAlign.center,
                  style: AppTypography.body.copyWith(
                    color: Colors.white,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  note,
                  textAlign: TextAlign.center,
                  style: AppTypography.caption.copyWith(color: soft),
                ),
              ],
            ),
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 8, 22, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  height: 52,
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.background,
                      side: const BorderSide(
                        color: AppColors.goldLight,
                        width: 1.5,
                      ),
                    ),
                    onPressed: onAgain,
                    child: Text(againLabel, style: _buttonText),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 54,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.goldLight,
                      foregroundColor: AppColors.deep,
                    ),
                    onPressed: onDone,
                    child: Text(doneLabel, style: _buttonText),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
