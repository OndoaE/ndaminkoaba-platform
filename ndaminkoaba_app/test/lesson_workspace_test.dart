import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ndaminkoaba_app/design_system/learning/lesson_hero.dart';
import 'package:ndaminkoaba_app/design_system/learning/lesson_step_bar.dart';
import 'package:ndaminkoaba_app/design_system/learning/pair_card.dart';
import 'package:ndaminkoaba_app/features/courses/domain/models/course_detail.dart';
import 'package:ndaminkoaba_app/features/lessons/domain/lesson_pairs.dart';
import 'package:ndaminkoaba_app/features/lessons/presentation/widgets/lesson_cards_view.dart';
import 'package:ndaminkoaba_app/features/lessons/presentation/widgets/lesson_outline.dart';
import 'package:ndaminkoaba_app/features/lessons/presentation/widgets/lesson_reading_view.dart';
import 'package:ndaminkoaba_app/features/lessons/presentation/widgets/lesson_workspace.dart';
import 'package:ndaminkoaba_app/l10n/app_localizations.dart';

// Placeholder text, long enough and accented enough to stress the layout.
final _long = 'w\u025b\u0301\u014b\u0254\u0300 ' * 14;
final _content = [
  for (var i = 1; i <= 6; i++) 'meaning $i: **word$i**',
  'meaning long: **$_long, [$_long]**',
].join('\n');

final _course = CourseDetail.fromJson({
  'id': 'c',
  'title': 'A course with quite a long title',
  'level': 'BEGINNER',
  'modules': [
    {
      'id': 'm',
      'title': 'A module',
      'orderNumber': 1,
      'lessons': [
        {'id': 'a', 'title': 'First lesson', 'orderNumber': 1},
        {'id': 'b', 'title': 'Second lesson', 'orderNumber': 2},
        {'id': 'c', 'title': 'Third lesson', 'orderNumber': 3},
      ],
    },
  ],
});

Widget _app({
  String locale = 'en',
  double textScale = 1,
  bool reducedMotion = false,
  String? content,
  Set<String>? completed = const {'a'},
  ValueChanged<String>? onSelect,
}) {
  final text = content ?? _content;
  final cards = LessonCards.parse(text);
  return MaterialApp(
    locale: Locale(locale),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(
        textScaler: TextScaler.linear(textScale),
        disableAnimations: reducedMotion,
      ),
      child: child!,
    ),
    home: Scaffold(
      body: LessonWorkspace(
        heading: const [Text('header')],
        heroBuilder: (openOutline) => LessonHero(
          title: 'A lesson title that runs over more than one line on a phone',
          eyebrow: 'Level',
          summary: 'A summary.',
          progress: 0.4,
          progressLabel: '2 of 5',
          onBookmark: () {},
          bookmarkTooltip: 'save',
          outlineLabel: 'outline-button',
          onOutline: openOutline,
        ),
        outlineBuilder: (beforeSelect) => LessonOutline(
          course: _course,
          currentLessonId: 'b',
          completed: completed,
          isFrench: locale == 'fr',
          onSelect: (id) {
            beforeSelect?.call();
            onSelect?.call(id);
          },
        ),
        lessonView: LessonReadingView(content: text),
        cardsView: cards == null ? null : LessonCardsView(cards: cards),
        footer: LessonStepBar(
          previousLabel: 'Previous',
          onPrevious: () {},
          primaryLabel: 'Terminer la le\u00e7on',
          primaryIcon: Icons.check_circle,
          onPrimary: () {},
        ),
      ),
    ),
  );
}

Future<void> _size(WidgetTester tester, double width) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = Size(width, 900);
  addTearDown(tester.view.reset);
}

void main() {
  for (final width in [375.0, 768.0, 1024.0, 1440.0]) {
    for (final locale in ['en', 'fr']) {
      for (final scale in [1.0, 1.6]) {
        testWidgets('no overflow at $width, $locale, text x$scale', (
          tester,
        ) async {
          await _size(tester, width);
          await tester.pumpWidget(_app(locale: locale, textScale: scale));
          await tester.pumpAndSettle();

          final cardsTab = locale == 'fr' ? 'Cartes' : 'Cards';
          await tester.ensureVisible(find.text(cardsTab));
          await tester.tap(find.text(cardsTab));
          await tester.pumpAndSettle();
          expect(find.byType(PairCard), findsNWidgets(7));

          final focus = locale == 'fr' ? 'Une \u00e0 une' : 'One at a time';
          await tester.ensureVisible(find.text(focus));
          await tester.tap(find.text(focus));
          await tester.pumpAndSettle();
          expect(find.byType(PairCard), findsOneWidget);
          expect(tester.takeException(), isNull);
        });
      }
    }
  }

  testWidgets('the outline has its own column only when there is room', (
    tester,
  ) async {
    await _size(tester, 1440);
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();
    expect(find.byType(LessonOutline), findsOneWidget);
    expect(find.text('outline-button'), findsNothing);

    tester.view.physicalSize = const Size(768, 900);
    await tester.pumpAndSettle();
    expect(find.byType(LessonOutline), findsNothing);
    await tester.tap(find.text('outline-button'));
    await tester.pumpAndSettle();
    expect(find.byType(LessonOutline), findsOneWidget);
  });

  testWidgets('locked lessons stay locked in the outline', (tester) async {
    await _size(tester, 1440);
    final opened = <String>[];
    await tester.pumpWidget(_app(completed: {}, onSelect: opened.add));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Third lesson'));
    await tester.pump();
    expect(opened, isEmpty);
    expect(
      find.text('Finish the previous lesson to unlock this one.'),
      findsOneWidget,
    );
    await tester.tap(find.text('First lesson'));
    expect(opened, ['a']);
  });

  testWidgets('unknown progress never opens a later lesson', (tester) async {
    await _size(tester, 1440);
    final opened = <String>[];
    await tester.pumpWidget(_app(completed: null, onSelect: opened.add));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Third lesson'));
    await tester.tap(find.text('First lesson'));
    expect(opened, ['a']);
  });

  testWidgets('a lesson without pairs offers no cards or switcher', (
    tester,
  ) async {
    await _size(tester, 768);
    await tester.pumpWidget(_app(content: 'Only a paragraph of explanation.'));
    await tester.pumpAndSettle();
    expect(find.text('Cards'), findsNothing);
    expect(find.text('Lesson'), findsNothing);
    expect(find.textContaining('paragraph of explanation'), findsOneWidget);
  });

  testWidgets('an empty lesson says so', (tester) async {
    await _size(tester, 375);
    await tester.pumpWidget(_app(content: ''));
    await tester.pumpAndSettle();
    expect(
      find.text('No content available for this lesson yet.'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('cards can be searched and stepped through by keyboard', (
    tester,
  ) async {
    await _size(tester, 768);
    await tester.pumpWidget(_app(reducedMotion: true));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Cards'));
    await tester.tap(find.text('Cards'));
    await tester.pump();

    await tester.enterText(find.byType(TextField), 'word3');
    await tester.pump();
    expect(find.byType(PairCard), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'zzz');
    await tester.pump();
    expect(find.text('No card matches your search.'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '');
    await tester.pump();

    // Choosing a card opens it on its own.
    await tester.ensureVisible(find.byType(PairCard).at(1));
    await tester.tap(find.byType(PairCard).at(1));
    await tester.pump();
    expect(find.text('2 of 7'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pump();
    expect(find.text('3 of 7'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pump();
    expect(find.text('2 of 7'), findsOneWidget);
    // With reduced motion, the lesson's own transitions take no time. (The
    // framework's button highlights are not ours to change.)
    final switchers = tester.widgetList<AnimatedSwitcher>(
      find.byType(AnimatedSwitcher),
    );
    expect(switchers, isNotEmpty);
    expect(switchers.map((s) => s.duration).toSet(), {Duration.zero});
  });

  testWidgets('looking at another view does not lose the search', (
    tester,
  ) async {
    await _size(tester, 768);
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Cards'));
    await tester.tap(find.text('Cards'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'word3');
    await tester.ensureVisible(find.text('Lesson'));
    await tester.tap(find.text('Lesson'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cards'));
    await tester.pumpAndSettle();
    expect(find.byType(PairCard), findsOneWidget);
  });

  testWidgets('the footer never cuts a button label on a phone', (
    tester,
  ) async {
    await _size(tester, 375);
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();
    for (final label in ['Previous', 'Terminer la le\u00e7on']) {
      final paragraph = tester.renderObject<RenderParagraph>(find.text(label));
      expect(
        paragraph.size.width,
        greaterThanOrEqualTo(
          paragraph.getMaxIntrinsicWidth(double.infinity) - 0.5,
        ),
        reason: label,
      );
    }
  });
}
