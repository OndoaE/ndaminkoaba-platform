import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_markdown/flutter_markdown.dart';

import '../../../../design_system/colors/app_colors.dart';
import '../../../../design_system/learning/pair_card.dart';
import '../../../../design_system/markdown/lesson_text_style.dart';
import '../../../../design_system/markdown/nda_markdown_extensions.dart';
import '../../../../design_system/motion/motion.dart';
import '../../../../design_system/radius/app_radius.dart';
import '../../../../design_system/spacing/app_spacing.dart';
import '../../../../design_system/typography/app_typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../domain/lesson_pairs.dart';

enum CardsMode { grid, focus }

/// The lesson as cards: all of them to browse, or one at a time. Both show the
/// same parsed items.
class LessonCardsView extends StatefulWidget {
  const LessonCardsView({super.key, required this.cards});

  final LessonCards cards;

  @override
  State<LessonCardsView> createState() => _LessonCardsViewState();
}

class _LessonCardsViewState extends State<LessonCardsView> {
  final _search = TextEditingController();

  /// Holds the keyboard while one card is shown, so the arrow keys move it.
  final _keys = FocusNode(debugLabel: 'lesson card');
  CardsMode _mode = CardsMode.grid;
  int _index = 0;

  @override
  void dispose() {
    _search.dispose();
    _keys.dispose();
    super.dispose();
  }

  void _setMode(CardsMode mode, {int? index}) {
    setState(() {
      _mode = mode;
      _index = index ?? _index;
    });
    if (mode != CardsMode.focus) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _keys.requestFocus();
    });
  }

  void _step(int by, int count) {
    final next = (_index + by).clamp(0, count - 1);
    if (next != _index) setState(() => _index = next);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final items = widget.cards.matching(_search.text);

    final search = TextField(
      controller: _search,
      onChanged: (_) => setState(() => _index = 0),
      decoration: InputDecoration(
        hintText: l10n.cardsSearchHint,
        prefixIcon: const Icon(Icons.search),
        isDense: true,
      ),
    );
    final modes = SegmentedButton<CardsMode>(
      showSelectedIcon: false,
      segments: [
        ButtonSegment(
          value: CardsMode.grid,
          icon: const Icon(Icons.grid_view_outlined, size: 18),
          label: Text(l10n.cardsGridModeLabel),
        ),
        ButtonSegment(
          value: CardsMode.focus,
          icon: const Icon(Icons.crop_portrait, size: 18),
          label: Text(l10n.cardsFocusModeLabel),
        ),
      ],
      selected: {_mode},
      onSelectionChanged: (value) => _setMode(value.first),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LayoutBuilder(
          builder: (context, constraints) => constraints.maxWidth < 560
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    search,
                    const SizedBox(height: AppSpacing.md),
                    modes,
                  ],
                )
              : Row(
                  children: [
                    Expanded(child: search),
                    const SizedBox(width: AppSpacing.md),
                    modes,
                  ],
                ),
        ),
        const SizedBox(height: AppSpacing.lg),
        if (items.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.xxl),
            child: Text(
              l10n.cardsNoMatch,
              style: AppTypography.body,
              textAlign: TextAlign.center,
            ),
          )
        else if (_mode == CardsMode.grid)
          _grid(items)
        else
          _focus(context, items),
      ],
    );
  }

  Widget _note(LessonText text) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(AppSpacing.lg),
    decoration: BoxDecoration(
      color: AppColors.cardAlt,
      borderRadius: AppRadius.medium,
    ),
    child: MarkdownBody(
      data: text.markdown,
      styleSheet: lessonTextStyle(),
      softLineBreak: true,
      inlineSyntaxes: ndaMarkdownInlineSyntaxes,
      builders: ndaMarkdownBuilders,
    ),
  );

  Widget _grid(List<LessonItem> items) => LayoutBuilder(
    builder: (context, constraints) {
      final columns = constraints.maxWidth >= 600 ? 2 : 1;
      final rows = <Widget>[];
      var row = <Widget>[];

      void flush() {
        if (row.isEmpty) return;
        while (row.length < columns) {
          row.add(const SizedBox.shrink());
        }
        rows.add(
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < row.length; i++) ...[
                  if (i > 0) const SizedBox(width: AppSpacing.md),
                  Expanded(child: row[i]),
                ],
              ],
            ),
          ),
        );
        row = [];
      }

      for (var i = 0; i < items.length; i++) {
        final item = items[i];
        switch (item) {
          case LessonPair():
            row.add(
              PairCard(
                lead: item.lead,
                emphasis: item.emphasis,
                trail: item.trail,
                onTap: () => _setMode(CardsMode.focus, index: i),
              ),
            );
            if (row.length == columns) flush();
          case LessonText():
            flush();
            rows.add(_note(item));
        }
      }
      flush();

      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0) const SizedBox(height: AppSpacing.md),
            rows[i],
          ],
        ],
      );
    },
  );

  Widget _focus(BuildContext context, List<LessonItem> items) {
    final l10n = AppLocalizations.of(context);
    final index = math.min(_index, items.length - 1);
    final item = items[index];
    final card = switch (item) {
      LessonPair() => PairCard(
        lead: item.lead,
        emphasis: item.emphasis,
        trail: item.trail,
        large: true,
      ),
      LessonText() => _note(item),
    };

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.arrowLeft): () =>
            _step(-1, items.length),
        const SingleActivator(LogicalKeyboardKey.arrowRight): () =>
            _step(1, items.length),
      },
      child: Focus(
        focusNode: _keys,
        child: Column(
          children: [
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onHorizontalDragEnd: (details) {
                final velocity = details.primaryVelocity ?? 0;
                if (velocity.abs() < 200) return;
                _step(velocity < 0 ? 1 : -1, items.length);
              },
              child: Semantics(
                liveRegion: true,
                child: AnimatedSwitcher(
                  duration: motionDuration(context),
                  child: KeyedSubtree(key: ValueKey(index), child: card),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton.outlined(
                  tooltip: l10n.cardPreviousTooltip,
                  onPressed: index > 0 ? () => _step(-1, items.length) : null,
                  icon: const Icon(Icons.chevron_left),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.xl,
                  ),
                  child: Text(
                    l10n.cardPositionLabel(index + 1, items.length),
                    style: AppTypography.body.copyWith(
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
                IconButton.filled(
                  tooltip: l10n.cardNextTooltip,
                  onPressed: index < items.length - 1
                      ? () => _step(1, items.length)
                      : null,
                  icon: const Icon(Icons.chevron_right),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
