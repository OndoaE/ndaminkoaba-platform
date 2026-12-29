import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:ndaminkoaba_app/design_system/markdown/lesson_text_format.dart';
import 'package:ndaminkoaba_app/features/lessons/domain/lesson_pairs.dart';

/// Checks the card reader against every stored lesson. The lessons are not kept
/// in the repository: point LESSON_DUMP at a JSON export of them to run this.
void main() {
  final path = Platform.environment['LESSON_DUMP'];

  test(
    'every lesson keeps every line, once and in order',
    () {
      final lessons =
          (jsonDecode(File(path!).readAsStringSync())['lessons'] as List)
              .cast<Map<String, dynamic>>();
      final compatible = {'content': 0, 'frenchContent': 0};
      var checked = 0;

      String solid(String value) => value.replaceAll(RegExp(r'\s'), '');

      for (final lesson in lessons) {
        for (final field in compatible.keys) {
          final source = (lesson[field] as String?) ?? '';
          final text = formatLessonText(source);
          final cards = LessonCards.parse(text);
          if (cards == null) continue;
          compatible[field] = compatible[field]! + 1;
          final name = '${lesson['title']} ($field)';

          final original = [
            for (final line in text.split('\n'))
              if (line.trim().isNotEmpty) line.trim(),
          ];
          final shown = [
            for (final item in cards.items)
              ...switch (item) {
                LessonPair() => [item.line],
                LessonText() => [
                  for (final line in item.markdown.split('\n'))
                    if (line.trim().isNotEmpty) line.trim(),
                ],
              },
          ];
          expect(shown, original, reason: name);

          // What a card draws, put back together, is the line itself.
          for (final pair in cards.items.whereType<LessonPair>()) {
            final rebuilt = '${pair.lead}:**${pair.emphasis}**${pair.trail}';
            final line = pair.line.endsWith(r'\')
                ? pair.line.substring(0, pair.line.length - 1)
                : pair.line;
            expect(solid(rebuilt), solid(line), reason: name);
          }
          checked += cards.pairCount;
        }
      }

      // Printed for the report.
      // ignore: avoid_print
      print(
        'lessons ${lessons.length} | card view: English ${compatible['content']}, '
        'French ${compatible['frenchContent']} | pair lines checked $checked',
      );

      final drinks = lessons.firstWhere((l) => l['title'] == 'Drinks');
      for (final field in compatible.keys) {
        expect(
          LessonCards.parse(
            formatLessonText(drinks[field] as String),
          )!.pairCount,
          34,
          reason: 'Drinks $field',
        );
      }
    },
    skip: path == null ? 'LESSON_DUMP is not set' : false,
  );
}
