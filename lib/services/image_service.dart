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
  Future<String?> pickImage();
}

/// [ImageService] that uses the phone's gallery, like attaching a photo in
/// a chat app. The photo is made smaller first, so it fits inside the post
/// in Firestore.
class PhoneImageService implements ImageService {
  PhoneImageService({ImagePicker? picker}) : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  @override
  Future<String?> pickImage() async {
    final XFile? file;
    try {
      file = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1080,
        maxHeight: 1080,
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
