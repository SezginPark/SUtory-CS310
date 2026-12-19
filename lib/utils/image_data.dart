import 'dart:convert';
import 'dart:typed_data';

/// Photos picked from the phone are saved inside the post as a data link:
/// `data:image/jpeg;base64,...`. This keeps them in Firestore together with
/// the post, so no extra storage is needed. Links to pictures on the web
/// (https://...) still work as before.
class ImageData {
  ImageData._();

  /// The largest photo that is accepted, after it was made smaller. A
  /// Firestore document can hold at most 1 MB, and the text form of the
  /// photo is about a third bigger than the photo itself.
  static const int maxBytes = 600 * 1024;

  /// Turns the bytes of a photo into a data link. Throws [ArgumentError]
  /// when the photo is bigger than [maxBytes].
  static String encode(Uint8List bytes) {
    if (bytes.length > maxBytes) {
      throw ArgumentError.value(bytes.length, 'bytes', 'Photo is too large');
    }
    return 'data:${_typeOf(bytes)};base64,${base64Encode(bytes)}';
  }

  /// PNG files start with these bytes; everything else is saved as JPEG,
  /// the format the picker makes. The picture itself is read the same way
  /// either way.
  static String _typeOf(Uint8List bytes) {
    const List<int> png = <int>[0x89, 0x50, 0x4E, 0x47];
    if (bytes.length < png.length) return 'image/jpeg';
    for (int i = 0; i < png.length; i++) {
      if (bytes[i] != png[i]) return 'image/jpeg';
    }
    return 'image/png';
  }

  /// Whether [url] is a photo saved inside the post.
  static bool isDataLink(String url) => url.startsWith('data:image/');

  /// The bytes of a data link, or null if it is not a valid one.
  static Uint8List? decode(String url) {
    if (!isDataLink(url)) return null;
    final int comma = url.indexOf(',');
    if (comma < 0) return null;
    try {
      return base64Decode(url.substring(comma + 1));
    } on FormatException {
      return null;
    }
  }
}
