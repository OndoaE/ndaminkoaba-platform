import 'package:flutter_test/flutter_test.dart';
import 'package:ndaminkoaba_app/design_system/markdown/lesson_text_format.dart';

// Placeholder strings: these tests are about spacing, not Ewondo.
const gap = lessonColumnSeparator;

void main() {
  group('formatLessonText', () {
    test('keeps a word and its meaning visibly apart', () {
      expect(formatLessonText('**word**\t(meaning)'), '**word**$gap(meaning)');
    });

    test('drops empty and trailing columns', () {
      expect(formatLessonText('a\t\tb\t'), 'a${gap}b');
    });

    test('does not let a leading tab create a code box', () {
      expect(formatLessonText('\tTitle\t**word**'), 'Title$gap**word**');
      expect(formatLessonText('      indented prose'), 'indented prose');
    });

    test('keeps list markers and nesting', () {
      expect(formatLessonText('- **a**\t(b)'), '- **a**$gap(b)');
      expect(formatLessonText('    - nested item'), '    - nested item');
      expect(formatLessonText('-\titem'), '- item');
    });

    test('leaves tables and ordinary text alone', () {
      const text = '| A | B |\n| --- | --- |\n| 1 | 2 |\n\nPlain line.';
      expect(formatLessonText(text), text);
    });

    test('never changes anything but spacing', () {
      const text = '- x\ty ?\n\t\u025b\u0301 \u014b\t(z) \u2014\n|\ta |';
      String solid(String s) =>
          s.replaceAll(RegExp('[\\s\u00b7\u2003]'), '');
      expect(solid(formatLessonText(text)), solid(text));
    });
  });
}
