import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// The lesson typeface must be declared where Flutter bundles it, or it is
/// silently missing and lesson text falls back to another font offline.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Andika and its licence are bundled with the app', () async {
    final manifest =
        jsonDecode(await rootBundle.loadString('FontManifest.json')) as List;
    final andika = manifest.cast<Map<String, dynamic>>().where(
      (family) => family['family'] == 'Andika',
    );
    expect(andika, hasLength(1));
    expect(andika.first['fonts'] as List, hasLength(3));
    for (final font in andika.first['fonts'] as List) {
      final bytes = await rootBundle.load((font as Map)['asset'] as String);
      expect(bytes.lengthInBytes, greaterThan(500000));
    }
    expect(
      await rootBundle.loadString('assets/fonts/andika/OFL.txt'),
      contains('SIL Open Font License'),
    );
  });
}
