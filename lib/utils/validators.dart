import '../models/account_type.dart';

/// Form validators. Each one returns an error message to show under the
/// field, or null when the value is valid.
class Validators {
  Validators._();

  static const String universityDomain = '@sabanciuniv.edu';
  static const String alumniDomain = '@alumni.sabanciuniv.edu';

  static String? requiredField(String? value, String fieldName) {
    if (value == null || value.trim().isEmpty) {
      return '$fieldName is required';
    }
    return null;
  }

  static String? username(String? value) {
    final String text = value?.trim() ?? '';
    if (text.isEmpty) return 'Username is required';
    if (text.length < 3) return 'Username must be at least 3 characters';
    if (text.length > 20) return 'Username must be at most 20 characters';
    if (!RegExp(r'^[a-zA-Z0-9_]+$').hasMatch(text)) {
      return 'Use only letters, numbers and underscores';
    }
    return null;
  }

  /// A student (@sabanciuniv.edu) or alumni (@alumni.sabanciuniv.edu)
  /// address. The list of domains is in [AccountType.domains].
  static String? universityEmail(String? value) {
    final String text = value?.trim() ?? '';
    if (text.isEmpty) return 'University email is required';
    if (AccountType.fromEmail(text) == null) {
      return 'Use your Sabancı University email';
    }
    return null;
  }

  static String? password(String? value) {
    final String text = value ?? '';
    if (text.isEmpty) return 'Password is required';
    if (text.length < 6) return 'Password must be at least 6 characters';
    return null;
  }

  static String? confirmPassword(String? value, String password) {
    if (value == null || value.isEmpty) return 'Please confirm your password';
    if (value != password) return 'Passwords do not match';
    return null;
  }

  static String? postTitle(String? value) {
    final String text = value?.trim() ?? '';
    if (text.isEmpty) return 'Title is required';
    if (text.length < 5) return 'Title must be at least 5 characters';
    if (text.length > 100) return 'Title must be at most 100 characters';
    return null;
  }

  /// One option of a poll. [otherOptions] are the texts of the other
  /// options, because two options must not be the same.
  static String? pollOption(String? value, Iterable<String> otherOptions) {
    final String text = value?.trim() ?? '';
    if (text.isEmpty) return 'Option cannot be empty';
    if (text.length > 60) return 'Option must be at most 60 characters';
    final bool isDuplicate = otherOptions.any(
      (String other) => other.trim().toLowerCase() == text.toLowerCase(),
    );
    if (isDuplicate) return 'Options must be different';
    return null;
  }

  static String? postContent(String? value) {
    final String text = value?.trim() ?? '';
    if (text.isEmpty) return 'Content is required';
    if (text.length < 10) return 'Content must be at least 10 characters';
    return null;
  }
}
