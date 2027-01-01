import 'package:shared_preferences/shared_preferences.dart';

/// Keeps each user's recent searches on the phone.
abstract class SearchHistoryService {
  /// The saved searches of [userId], newest first. Empty when nothing was
  /// saved yet or the saved data cannot be read.
  Future<List<String>> load(String userId);

  /// Replaces the saved searches of [userId].
  Future<void> save(String userId, List<String> searches);
}

/// [SearchHistoryService] that stores the searches with Shared
/// Preferences, under a key with the user's id. So every account on the
/// phone has its own list, and the next user never sees the previous
/// user's searches.
class PrefsSearchHistoryService implements SearchHistoryService {
  const PrefsSearchHistoryService();

  static const String _keyPrefix = 'recent_searches_';

  static String keyFor(String userId) => '$_keyPrefix$userId';

  @override
  Future<List<String>> load(String userId) async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      return prefs.getStringList(keyFor(userId)) ?? const <String>[];
    } catch (_) {
      // Missing storage or a value of the wrong type: start with an empty
      // list instead of crashing.
      return const <String>[];
    }
  }

  @override
  Future<void> save(String userId, List<String> searches) async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(keyFor(userId), searches);
    } catch (_) {
      // Best effort: the list still works until the app is closed.
    }
  }
}
