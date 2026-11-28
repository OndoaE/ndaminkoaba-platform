/// Prepares stored lesson text for display. The stored text is never changed,
/// and only whitespace is altered: no letter, mark or punctuation is touched.
///
/// Many lessons were typed with tabs to line up a word and its meaning. Markdown
/// shows a tab as an ordinary gap, so the two run together, and a line that
/// starts with a tab turns into a grey "code" box.
String formatLessonText(String source) =>
    source.replaceAll('\r\n', '\n').split('\n').map(_formatLine).join('\n');

/// Shown where a tab separated two columns: em spaces around a middle dot.
const lessonColumnSeparator = '\u2003\u00b7\u2003';

final _listItem = RegExp(r'^([ \t]*(?:[-*+]|\d+\.)[ \t]+)(.*)$');
final _indented = RegExp(r'^(?: {4,}|\t)');

String _formatLine(String line) {
  if (!line.contains('\t') && !_indented.hasMatch(line)) return line;

  // Table rows only need their tabs turned back into plain spaces.
  if (line.trimLeft().startsWith('|')) {
    return line.trimLeft().replaceAll('\t', ' ');
  }

  // A list item keeps its marker and nesting.
  final item = _listItem.firstMatch(line);
  if (item != null) {
    return item[1]!.replaceAll('\t', ' ') + _columns(item[2]!);
  }
  return _columns(line);
}

String _columns(String text) => text
    .split('\t')
    .map((part) => part.trim())
    .where((part) => part.isNotEmpty)
    .join(lessonColumnSeparator);
