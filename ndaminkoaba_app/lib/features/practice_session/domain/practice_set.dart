import 'dart:math';

import '../../vocabulary/domain/vocabulary_word.dart';

/// A short practice round built only from real vocabulary entries. Nothing is
/// written or invented: words and meanings are shown exactly as stored.
class PracticeSet {
  PracticeSet._(this.words);

  static const size = 3;

  /// Longer entries do not fit on an answer button.
  static const _maxLength = 28;

  final List<VocabularyWord> words;

  /// Words usable in an exercise: a word and both meanings, short enough for a
  /// button. Within the result no word or meaning repeats, so every question
  /// has exactly one right answer. Both languages are required so that
  /// switching the app language does not change which words are practised.
  static List<VocabularyWord> eligible(List<VocabularyWord> source) {
    bool fits(String? text) {
      final value = text?.trim() ?? '';
      return value.isNotEmpty && value.length <= _maxLength;
    }

    final words = <String>{};
    final english = <String>{};
    final french = <String>{};
    final result = <VocabularyWord>[];

    for (final entry in source) {
      if (!fits(entry.word) ||
          !fits(entry.englishMeaning) ||
          !fits(entry.frenchMeaning)) {
        continue;
      }
      final word = entry.word.trim().toLowerCase();
      final en = entry.englishMeaning!.trim().toLowerCase();
      final fr = entry.frenchMeaning!.trim().toLowerCase();
      if (words.contains(word) || english.contains(en) || french.contains(fr)) {
        continue;
      }
      words.add(word);
      english.add(en);
      french.add(fr);
      result.add(entry);
    }
    return result;
  }

  /// The three words for [date]. The same day always gives the same words.
  static PracticeSet? daily(List<VocabularyWord> source, DateTime date) {
    final pool = eligible(source)..sort((a, b) => a.id.compareTo(b.id));
    if (pool.length < size) return null;

    final day = DateTime.utc(
      date.year,
      date.month,
      date.day,
    ).difference(DateTime.utc(2026)).inDays;
    final start = (day * size) % pool.length;

    return PracticeSet._([
      for (var i = 0; i < size; i++) pool[(start + i) % pool.length],
    ]);
  }

  /// The first three usable words of a lesson, or null if it has fewer.
  static PracticeSet? fromLesson(List<VocabularyWord> lessonWords) {
    final pool = eligible(lessonWords);
    if (pool.length < size) return null;
    return PracticeSet._(pool.take(size).toList());
  }

  static String meaningOf(VocabularyWord word, {required bool french}) =>
      (french ? word.frenchMeaning : word.englishMeaning)!.trim();

  static bool hasAudio(VocabularyWord word) =>
      (word.audioUrl ?? '').trim().isNotEmpty;

  /// The two multiple-choice questions that come before matching. A listening
  /// question is only asked when there is a recording to listen to.
  List<ChoiceExercise> choiceExercises() {
    final recorded = words.indexWhere(hasAudio);
    final first = recorded >= 0 ? recorded : 1;

    return [
      ChoiceExercise(
        kind: recorded >= 0
            ? ExerciseKind.listen
            : ExerciseKind.wordForMeaning,
        target: words[first],
        options: _shuffled(1),
      ),
      ChoiceExercise(
        kind: ExerciseKind.meaningForWord,
        target: words[(first + 1) % size],
        options: _shuffled(2),
      ),
    ];
  }

  /// The order of the meanings in the matching exercise: never the same order
  /// as the words, which would give the answers away.
  List<VocabularyWord> matchMeanings() {
    final order = _shuffled(3);
    final sameOrder = List.generate(
      size,
      (i) => order[i].id == words[i].id,
    ).every((same) => same);
    return sameOrder ? [...order.skip(1), order.first] : order;
  }

  /// A shuffle that stays the same while the screen rebuilds.
  List<VocabularyWord> _shuffled(int salt) {
    final seed = Object.hashAll([salt, ...words.map((w) => w.id)]);
    return [...words]..shuffle(Random(seed));
  }
}

enum ExerciseKind { listen, wordForMeaning, meaningForWord }

class ChoiceExercise {
  const ChoiceExercise({
    required this.kind,
    required this.target,
    required this.options,
  });

  final ExerciseKind kind;
  final VocabularyWord target;
  final List<VocabularyWord> options;
}
