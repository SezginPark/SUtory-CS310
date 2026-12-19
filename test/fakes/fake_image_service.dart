import 'dart:convert';

import 'package:sutory/services/image_service.dart';
import 'package:sutory/utils/image_data.dart';

/// A real 1x1 PNG, so tests can show a picked photo.
final String fakePhoto = ImageData.encode(
  base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA'
    '60e6kgAAAABJRU5ErkJggg==',
  ),
);

/// [ImageService] for tests: "picks" [fakePhoto] without opening the
/// phone's gallery.
class FakeImageService implements ImageService {
  /// When true the user closes the picker without choosing a photo.
  bool cancel = false;

  /// When set, picking fails with this message.
  String? failWith;

  int picks = 0;

  /// The size asked for in the last pick.
  double? lastMaxSide;

  @override
  Future<String?> pickImage({double maxSide = 1080}) async {
    picks++;
    lastMaxSide = maxSide;
    final String? failure = failWith;
    if (failure != null) throw ImagePickException(failure);
    return cancel ? null : fakePhoto;
  }
}
