import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Draws text with the bundled lesson typeface and returns its pixels.
Future<Uint8List> _draw(String text) async {
  final builder =
      ui.ParagraphBuilder(ui.ParagraphStyle(fontFamily: 'Andika', fontSize: 64))
        ..pushStyle(ui.TextStyle(color: const ui.Color(0xFF000000)))
        ..addText(text);
  final paragraph = builder.build()
    ..layout(const ui.ParagraphConstraints(width: 600));
  final recorder = ui.PictureRecorder();
  ui.Canvas(recorder).drawParagraph(paragraph, ui.Offset.zero);
  final image = await recorder.endRecording().toImage(600, 120);
  final bytes = await image.toByteData();
  return bytes!.buffer.asUint8List();
}

void main() {
  testWidgets('the bundled typeface draws tone marks and extended letters', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final loader = FontLoader('Andika')
        ..addFont(
          File('assets/fonts/andika/Andika-Regular.ttf').readAsBytes().then(
            (bytes) => ByteData.view(Uint8List.fromList(bytes).buffer),
          ),
        );
      await loader.load();

      // A combining mark must change the picture, on each extended letter.
      for (final letter in ['\u025b', '\u0254', '\u0259', '\u014b']) {
        for (final mark in ['\u0300', '\u0301', '\u0302', '\u030c']) {
          expect(
            await _draw('$letter$mark'),
            isNot(equals(await _draw(letter))),
            reason: 'U+${mark.codeUnitAt(0).toRadixString(16)} on $letter',
          );
        }
      }

      // Three book records use the old tone marks U+0340 and U+0341, which the
      // typeface lacks. They must still draw as the standard marks, with the
      // stored text left as it is.
      expect(await _draw('e\u0340'), equals(await _draw('e\u0300')));
      expect(await _draw('e\u0341'), equals(await _draw('e\u0301')));
    });
  });
}
