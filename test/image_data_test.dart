import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:sutory/utils/image_data.dart';

import 'fakes/fake_image_service.dart';

void main() {
  test('a picked photo becomes a data link and back', () {
    final Uint8List bytes = Uint8List.fromList(<int>[0xFF, 0xD8, 1, 2, 3]);
    final String link = ImageData.encode(bytes);

    expect(link, startsWith('data:image/jpeg;base64,'));
    expect(ImageData.isDataLink(link), isTrue);
    expect(ImageData.decode(link), bytes);
  });

  test('PNG photos keep their type', () {
    expect(fakePhoto, startsWith('data:image/png;base64,'));
  });

  test('web links are not data links', () {
    const String web = 'https://example.com/a.png';
    expect(ImageData.isDataLink(web), isFalse);
    expect(ImageData.decode(web), isNull);
  });

  test('a broken data link does not crash', () {
    expect(ImageData.decode('data:image/png;base64,%%%'), isNull);
    expect(ImageData.decode('data:image/png'), isNull);
  });

  test('photos that do not fit in a Firestore document are refused', () {
    final Uint8List tooBig = Uint8List(ImageData.maxBytes + 1);
    expect(() => ImageData.encode(tooBig), throwsArgumentError);
    // The largest accepted photo still fits in 1 MB as text.
    final String largest = ImageData.encode(Uint8List(ImageData.maxBytes));
    expect(largest.length, lessThan(1000 * 1000));
  });
}
