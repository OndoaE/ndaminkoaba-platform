import 'package:flutter_test/flutter_test.dart';
import 'package:ndaminkoaba_app/features/courses/domain/models/course_detail.dart';
import 'package:ndaminkoaba_app/features/dashboard/domain/next_lesson.dart';
import 'package:ndaminkoaba_app/features/practice_session/domain/practice_set.dart';
import 'package:ndaminkoaba_app/features/vocabulary/domain/vocabulary_word.dart';

// Made-up placeholder strings: these tests are about the rules, not Ewondo.
VocabularyWord word(
  String id, {
  String? text,
  String? en,
  String? fr,
  String? audio,
}) => VocabularyWord(
  id: id,
  word: text ?? 'word-$id',
  englishMeaning: en ?? 'meaning-$id',
  frenchMeaning: fr ?? 'sens-$id',
  difficulty: 'BEGINNER',
  audioUrl: audio,
);

void main() {
  group('PracticeSet.eligible', () {
    test('drops entries that are incomplete or too long', () {
      final result = PracticeSet.eligible([
        word('1'),
        word('2', en: ''),
        word('3', fr: '   '),
        word('4', en: 'x' * 29),
        word('5', text: ''),
      ]);
      expect(result.map((w) => w.id), ['1']);
    });

    test('never repeats a word or a meaning', () {
      final result = PracticeSet.eligible([
        word('1', text: 'same', en: 'house', fr: 'maison'),
        word('2', text: 'SAME', en: 'tree', fr: 'arbre'),
        word('3', en: 'House', fr: 'case'),
        word('4', en: 'river', fr: 'Maison'),
        word('5', en: 'sun', fr: 'soleil'),
      ]);
      expect(result.map((w) => w.id), ['1', '5']);
    });
  });

  group('PracticeSet.daily', () {
    final words = [for (var i = 0; i < 10; i++) word('$i')];

    test('gives the same words all day and new ones the next day', () {
      final morning = PracticeSet.daily(words, DateTime(2026, 3, 1, 7))!;
      final night = PracticeSet.daily(words, DateTime(2026, 3, 1, 23))!;
      final tomorrow = PracticeSet.daily(words, DateTime(2026, 3, 2))!;

      expect(night.words.map((w) => w.id), morning.words.map((w) => w.id));
      expect(
        tomorrow.words.map((w) => w.id),
        isNot(morning.words.map((w) => w.id)),
      );
    });

    test('does not depend on the order the server sends', () {
      final a = PracticeSet.daily(words, DateTime(2026, 3, 1))!;
      final b = PracticeSet.daily(
        words.reversed.toList(),
        DateTime(2026, 3, 1),
      )!;
      expect(b.words.map((w) => w.id), a.words.map((w) => w.id));
    });

    test('needs three usable words', () {
      expect(PracticeSet.daily(words.take(2).toList(), DateTime(2026)), isNull);
      expect(PracticeSet.fromLesson(words.take(2).toList()), isNull);
    });
  });

  group('exercises', () {
    test('has no listening question without a recording', () {
      final set = PracticeSet.fromLesson([word('a'), word('b'), word('c')])!;
      expect(
        set.choiceExercises().map((e) => e.kind),
        isNot(contains(ExerciseKind.listen)),
      );
    });

    test('listens to the word that has the recording', () {
      final set = PracticeSet.fromLesson([
        word('a'),
        word('b'),
        word('c', audio: '/uploads/audio/c.mp3'),
      ])!;
      final first = set.choiceExercises().first;
      expect(first.kind, ExerciseKind.listen);
      expect(first.target.id, 'c');
    });

    test('offers each word once, including the right answer', () {
      final set = PracticeSet.fromLesson([word('a'), word('b'), word('c')])!;
      for (final exercise in set.choiceExercises()) {
        expect(exercise.options.map((w) => w.id).toSet(), {'a', 'b', 'c'});
        expect(exercise.options, contains(exercise.target));
      }
    });

    test('never lines the meanings up with their words', () {
      for (var i = 0; i < 40; i++) {
        final set = PracticeSet.fromLesson([
          word('a$i'),
          word('b$i'),
          word('c$i'),
        ])!;
        expect(
          set.matchMeanings().map((w) => w.id),
          isNot(set.words.map((w) => w.id)),
        );
      }
    });
  });

  group('NextLesson.find', () {
    CourseDetailLesson lesson(String id, int order) => CourseDetailLesson(
      id: id,
      title: id,
      summary: '',
      orderNumber: order,
    );
    CourseDetailModule module(
      String id,
      int order,
      List<CourseDetailLesson> lessons,
    ) => CourseDetailModule(
      id: id,
      title: id,
      description: '',
      orderNumber: order,
      lessons: lessons,
    );
    final course = CourseDetail(
      id: 'c',
      title: 'c',
      description: '',
      level: 'BEGINNER',
      modules: [
        module('m2', 2, [lesson('l3', 1)]),
        module('m1', 1, [lesson('l2', 2), lesson('l1', 1)]),
      ],
    );

    test('follows module and lesson order, not the order sent', () {
      final next = NextLesson.find(course, {'l1'})!;
      expect(next.lesson.id, 'l2');
      expect(next.number, 2);
      expect(next.totalLessons, 3);
      expect(next.moduleSteps, [true, false]);
    });

    test('moves on to the next module and ends when all are done', () {
      expect(NextLesson.find(course, {'l1', 'l2'})!.lesson.id, 'l3');
      expect(NextLesson.find(course, {'l1', 'l2', 'l3'}), isNull);
    });
  });
}
