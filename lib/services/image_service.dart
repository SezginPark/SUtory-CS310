import 'package:image_picker/image_picker.dart';

import '../utils/image_data.dart';

/// Thrown by an [ImageService] with a message that can be shown to the
/// user.
class ImagePickException implements Exception {
  const ImagePickException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Lets the user choose a photo for a post.
abstract class ImageService {
  /// Opens the phone's photo picker. Returns the photo as a data link (see
  /// [ImageData]), or null if the user closed the picker without choosing.
  /// The photo is made at most [maxSide] pixels wide and high; profile
  /// photos use a small size so every post can show them.
  Future<String?> pickImage({double maxSide = 1080});
}

/// [ImageService] that uses the phone's gallery, like attaching a photo in
/// a chat app. The photo is made smaller first, so it fits inside the post
/// in Firestore.
class PhoneImageService implements ImageService {
  PhoneImageService({ImagePicker? picker}) : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  @override
  Future<String?> pickImage({double maxSide = 1080}) async {
    final XFile? file;
    try {
      file = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: maxSide,
        maxHeight: maxSide,
        imageQuality: 70,
      );
    } catch (error) {
      throw const ImagePickException('Could not open your photos.');
    }
    if (file == null) return null;
    try {
      return ImageData.encode(await file.readAsBytes());
    } on ArgumentError {
      throw const ImagePickException(
        'This photo is too large. Please choose a smaller one.',
      );
    } catch (error) {
      throw const ImagePickException('Could not read this photo.');
    }
  }
}
