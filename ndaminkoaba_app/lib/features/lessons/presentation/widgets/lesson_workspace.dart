import 'package:flutter/material.dart';

import '../../../../design_system/colors/app_colors.dart';
import '../../../../design_system/motion/motion.dart';
import '../../../../design_system/spacing/app_spacing.dart';
import '../../../../l10n/app_localizations.dart';

enum LessonViewKind { lesson, cards, practice }

/// The layout of a lesson: the course outline beside it when there is room, one
/// readable column, and the step controls fixed underneath. It draws what it is
/// given and loads nothing.
class LessonWorkspace extends StatefulWidget {
  const LessonWorkspace({
    super.key,
    required this.heading,
    required this.heroBuilder,
    required this.lessonView,
    this.cardsView,
    this.practiceView,
    this.outlineBuilder,
    required this.footer,
  });

  /// Header, breadcrumb and any notice above the hero.
  final List<Widget> heading;

  /// Builds the hero. It is handed a way to open the outline when the outline
  /// is not already on screen.
  final Widget Function(VoidCallback? openOutline) heroBuilder;

  /// The complete lesson. Always offered.
  final Widget lessonView;
  final Widget? cardsView;
  final Widget? practiceView;

  /// [beforeSelect] is called before moving to another lesson, so a sheet can
  /// close itself first.
  final Widget Function(VoidCallback? beforeSelect)? outlineBuilder;
  final Widget footer;

  /// Content width at which the outline gets its own column.
  static const outlineBreakpoint = 1040.0;
  static const outlineWidth = 280.0;
  static const readingWidth = 800.0;

  @override
  State<LessonWorkspace> createState() => _LessonWorkspaceState();
}

class _LessonWorkspaceState extends State<LessonWorkspace> {
  LessonViewKind _selected = LessonViewKind.lesson;

  /// Views are built the first time they are opened and then kept, so a search
  /// or a recording is not lost by looking at another view.
  final _opened = {LessonViewKind.lesson};

  Map<LessonViewKind, Widget> get _views => {
    LessonViewKind.lesson: widget.lessonView,
    if (widget.cardsView != null) LessonViewKind.cards: widget.cardsView!,
    if (widget.practiceView != null)
      LessonViewKind.practice: widget.practiceView!,
  };

  void _openOutlineSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheetContext) => SizedBox(
        height: MediaQuery.sizeOf(sheetContext).height * 0.7,
        child: widget.outlineBuilder!(() => Navigator.of(sheetContext).pop()),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final views = _views;
    final selected = views.containsKey(_selected)
        ? _selected
        : LessonViewKind.lesson;

    return LayoutBuilder(
      builder: (context, constraints) {
        final outlineColumn =
            widget.outlineBuilder != null &&
            constraints.maxWidth >= LessonWorkspace.outlineBreakpoint;
        final gutter = constraints.maxWidth < 600
            ? AppSpacing.lg
            : AppSpacing.xl;

        final main = Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  gutter,
                  AppSpacing.lg,
                  gutter,
                  AppSpacing.xxl,
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: LessonWorkspace.readingWidth,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        ...widget.heading,
                        widget.heroBuilder(
                          widget.outlineBuilder == null || outlineColumn
                              ? null
                              : _openOutlineSheet,
                        ),
                        if (views.length > 1) ...[
                          const SizedBox(height: AppSpacing.xl),
                          SegmentedButton<LessonViewKind>(
                            showSelectedIcon: false,
                            segments: [
                              for (final kind in views.keys)
                                ButtonSegment(
                                  value: kind,
                                  label: Text(switch (kind) {
                                    LessonViewKind.lesson =>
                                      l10n.lessonViewReadLabel,
                                    LessonViewKind.cards =>
                                      l10n.lessonViewCardsLabel,
                                    LessonViewKind.practice =>
                                      l10n.lessonViewPracticeLabel,
                                  }),
                                ),
                            ],
                            selected: {selected},
                            onSelectionChanged: (value) => setState(() {
                              _selected = value.first;
                              _opened.add(value.first);
                            }),
                          ),
                        ],
                        const SizedBox(height: AppSpacing.lg),
                        for (final entry in views.entries)
                          if (_opened.contains(entry.key) ||
                              entry.key == selected)
                            Visibility(
                              key: ValueKey(entry.key),
                              visible: entry.key == selected,
                              maintainState: true,
                              child: AnimatedOpacity(
                                opacity: entry.key == selected ? 1 : 0,
                                duration: motionDuration(context),
                                child: entry.value,
                              ),
                            ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            widget.footer,
          ],
        );

        if (!outlineColumn) return main;

        return Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              width: LessonWorkspace.outlineWidth,
              child: DecoratedBox(
                decoration: const BoxDecoration(
                  border: Border(right: BorderSide(color: AppColors.divider)),
                ),
                child: widget.outlineBuilder!(null),
              ),
            ),
            Expanded(child: main),
          ],
        );
      },
    );
  }
}
