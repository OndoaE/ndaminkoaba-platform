/// Reads lesson text for the card view. It is a way of *presenting* lines that
/// look like `text : **text**`; it says nothing about what either side means or
/// which language it is in, and it never changes, saves or invents anything.
library;

/// A piece of a lesson, in the order it was written.
sealed class LessonItem {
  const LessonItem();
}

/// One `lead : **emphasis**` line.
class LessonPair extends LessonItem {
  const LessonPair({
    required this.lead,
    required this.emphasis,
    required this.trail,
    required this.line,
  });

  /// The text before the colon.
  final String lead;

  /// The text the author put in bold.
  final String emphasis;

  /// Punctuation written after the bold text, if any.
  final String trail;

  /// The whole line, as written.
  final String line;
}

/// Lines that are not pairs, kept together so tables and lists stay whole.
class LessonText extends LessonItem {
  const LessonText(this.markdown);

  final String markdown;
}

class LessonCards {
  const LessonCards(this.items);

  final List<LessonItem> items;

  int get pairCount => items.whereType<LessonPair>().length;

  /// Cards are only offered when a lesson is mostly made of pairs.
  static const minimumPairs = 3;
  static const minimumShare = 0.8;

  static final _pair = RegExp(
    r'^([^:*|`]+?)\s*:\s*\*\*([^*]+)\*\*([.,;!?\u2026]*)\s*\\?$',
  );

  /// Markdown block markers. A line starting with one is a list, heading or
  /// quote, which a card would not show faithfully.
  static final _blockMarker = RegExp(r'^(?:[-+>#]|\d+[.)])(?:\s|$)');

  /// Returns null when the lesson should only be read as it is.
  static LessonCards? parse(String text) {
    if (text.contains('```')) return null;

    final items = <LessonItem>[];
    final other = <String>[];
    var pairs = 0;
    var lines = 0;

    void flush() {
      while (other.isNotEmpty && other.first.trim().isEmpty) {
        other.removeAt(0);
      }
      while (other.isNotEmpty && other.last.trim().isEmpty) {
        other.removeLast();
      }
      if (other.isNotEmpty) items.add(LessonText(other.join('\n')));
      other.clear();
    }

    for (final line in text.replaceAll('\r\n', '\n').split('\n')) {
      final trimmed = line.trim();
      if (trimmed.isNotEmpty) lines++;

      final match = _blockMarker.hasMatch(trimmed)
          ? null
          : _pair.firstMatch(trimmed);
      final lead = match?[1]?.trim() ?? '';
      final emphasis = match?[2]?.trim() ?? '';

      if (match == null ||
          lead.isEmpty ||
          emphasis.isEmpty ||
          _blockMarker.hasMatch(emphasis)) {
        other.add(line);
        continue;
      }

      flush();
      pairs++;
      items.add(
        LessonPair(
          lead: lead,
          emphasis: emphasis,
          trail: match[3] ?? '',
          line: trimmed,
        ),
      );
    }
    flush();

    if (pairs < minimumPairs || pairs / lines < minimumShare) return null;
    return LessonCards(items);
  }

  /// The items that contain [query]. Comparison ignores case and accents, and
  /// works on a copy: what is shown is always the stored text.
  List<LessonItem> matching(String query) {
    final wanted = foldForSearch(query.trim());
    if (wanted.isEmpty) return items;
    return [
      for (final item in items)
        if (item is LessonPair && foldForSearch(item.line).contains(wanted))
          item,
    ];
  }
}

final _markup = RegExp(r'</?(?:sup|u)>|\*\*|\\');
final _combining = RegExp('[\u0300-\u036f]');

/// Accented letters and the plain letter each is found by. Stored text may hold
/// either one composed character or a letter followed by a combining mark, so
/// both are reduced to the same plain form.
const _accented = {
  'a': '\u00e0\u00e1\u00e2\u00e3\u00e4\u00e5\u0101\u01ce',
  'c': '\u00e7',
  'e': '\u00e8\u00e9\u00ea\u00eb\u0113\u011b\u1eb9',
  'i': '\u00ec\u00ed\u00ee\u00ef\u012b\u01d0\u1ecb',
  'm': '\u1e3f',
  'n': '\u00f1\u0144\u01f9',
  'o': '\u00f2\u00f3\u00f4\u00f5\u00f6\u014d\u01d2\u1ecd',
  'u': '\u00f9\u00fa\u00fb\u00fc\u016b\u01d4\u1ee5',
};

final Map<int, String> _plain = {
  for (final entry in _accented.entries)
    for (final rune in entry.value.runes) rune: entry.key,
};

String foldForSearch(String value) {
  final lower = value.replaceAll(_markup, '').toLowerCase();
  final buffer = StringBuffer();
  for (final rune in lower.runes) {
    buffer.write(_plain[rune] ?? String.fromCharCode(rune));
  }
  return buffer.toString().replaceAll(_combining, '');
}
