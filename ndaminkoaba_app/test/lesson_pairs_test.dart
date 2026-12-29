import 'package:flutter_test/flutter_test.dart';
import 'package:ndaminkoaba_app/features/courses/domain/lesson_order.dart';
import 'package:ndaminkoaba_app/features/courses/domain/models/course_detail.dart';
import 'package:ndaminkoaba_app/features/lessons/domain/lesson_pairs.dart';

// Placeholder strings: these tests are about structure, not any language.
void main() {
  List<LessonPair> pairsOf(LessonCards cards) =>
      cards.items.whereType<LessonPair>().toList();

  group('LessonCards.parse', () {
    test('reads pairs in order, keeping repeats, variants and brackets', () {
      final cards = LessonCards.parse(
        'one: **alpha, alfa, [a]**\ntwo : **(b)beta**.\none: **alpha, alfa, [a]**',
      )!;
      expect(pairsOf(cards).map((p) => (p.lead, p.emphasis, p.trail)), [
        ('one', 'alpha, alfa, [a]', ''),
        ('two', '(b)beta', '.'),
        ('one', 'alpha, alfa, [a]', ''),
      ]);
    });

    test('keeps lines that are not pairs, where they were', () {
      final cards = LessonCards.parse(
        'A heading line\n\na: **1**\nb: **2**\nc: **3**\nd: **4**\ne: **5**\n'
        'f: **6**\ng: **7**\nh: **8**\nA closing note',
      )!;
      expect((cards.items.first as LessonText).markdown, 'A heading line');
      expect((cards.items.last as LessonText).markdown, 'A closing note');
      expect(cards.pairCount, 8);
    });

    test('keeps a table between pairs as one block', () {
      const table = '| x | y |\n| --- | --- |\n| 1 | 2 |';
      final cards = LessonCards.parse(
        '${List.generate(20, (i) => 'k$i: **v$i**').join('\n')}\n\n$table',
      )!;
      expect((cards.items.last as LessonText).markdown, table);
    });

    test('offers no cards when the lesson is not mostly pairs', () {
      expect(LessonCards.parse('a: **1**\nb: **2**'), isNull);
      expect(
        LessonCards.parse('a: **1**\nb: **2**\nc: **3**\nprose\nmore prose'),
        isNull,
      );
      expect(LessonCards.parse(''), isNull);
      expect(LessonCards.parse('Just a paragraph about something.'), isNull);
    });

    test('leaves lists, headings, tables and code to the reading view', () {
      expect(LessonCards.parse('- a: **1**\n- b: **2**\n- c: **3**'), isNull);
      expect(
        LessonCards.parse('1. a: **1**\n2. b: **2**\n3. c: **3**'),
        isNull,
      );
      expect(LessonCards.parse('| a: **1** |\n| b: **2** |'), isNull);
      expect(
        LessonCards.parse('```\na: **1**\nb: **2**\nc: **3**\n```'),
        isNull,
      );
    });

    test('treats a trailing hard line break as layout, not text', () {
      final cards = LessonCards.parse('a: **1**\\\nb: **2**\\\nc: **3**')!;
      expect(pairsOf(cards).map((p) => p.emphasis), ['1', '2', '3']);
      expect(pairsOf(cards).map((p) => p.trail), ['', '', '']);
    });
  });

  group('search', () {
    // e with a combining acute, o with a precomposed grave.
    final cards = LessonCards.parse(
      'first: **be\u0301ta**\nsecond: **g\u00f2ma**\nthird: **delta**',
    )!;
    List<String> found(String query) => cards
        .matching(query)
        .whereType<LessonPair>()
        .map((p) => p.lead)
        .toList();

    test('ignores case and accents, however they are stored', () {
      expect(found('BETA'), ['first']);
      expect(found('b\u00e9ta'), ['first']);
      expect(found('goma'), ['second']);
      expect(found('third'), ['third']);
      expect(found('nothing'), isEmpty);
    });

    test('shows everything for an empty search and never edits the text', () {
      expect(found('  '), ['first', 'second', 'third']);
      expect(cards.items.whereType<LessonPair>().first.emphasis, 'be\u0301ta');
    });
  });

  test('the outline locks lessons exactly as the course page does', () {
    final course = CourseDetail.fromJson({
      'id': 'c',
      'modules': [
        {
          'id': 'm2',
          'orderNumber': 2,
          'lessons': [
            {'id': 'd', 'orderNumber': 1},
          ],
        },
        {
          'id': 'm1',
          'orderNumber': 1,
          'lessons': [
            {'id': 'b', 'orderNumber': 2},
            {'id': 'a', 'orderNumber': 1},
            {'id': 'c', 'orderNumber': 3},
          ],
        },
      ],
    });
    expect(lessonsInCourseOrder(course).map((l) => l.id), ['a', 'b', 'c', 'd']);
    expect(lockedLessonIds(course, {}), {'b', 'c', 'd'});
    expect(lockedLessonIds(course, {'a', 'c'}), {'c'});
  });
}
