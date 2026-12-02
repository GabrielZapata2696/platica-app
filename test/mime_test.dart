import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:platica/ia/extraer_gastos.dart';

void main() {
  test('mimeDe reconoce PNG, WebP y cae en JPEG', () {
    expect(mimeDe(Uint8List.fromList([0x89, 0x50, 0x4E, 0x47, 0, 0, 0, 0])), 'image/png');
    expect(
      mimeDe(Uint8List.fromList([0x52, 0x49, 0x46, 0x46, 0, 0, 0, 0, 0x57, 0x45, 0x42, 0x50])),
      'image/webp',
    );
    expect(mimeDe(Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE0])), 'image/jpeg');
    expect(mimeDe(Uint8List(0)), 'image/jpeg');
  });
}
