import 'package:flutter/foundation.dart';

import '../services/search_history_service.dart';
import '../utils/turkish_text.dart';

/// The signed-in user's recent searches, shown on the Search screen while
/// the search box is empty. They are saved on the phone through a
/// [SearchHistoryService], so they are still there after the app is closed.
///
/// Every user has their own list: [loadFor] switches to the list of the
/// user who logged in, and `loadFor(null)` (logout) empties it.
class SearchHistory extends ChangeNotifier {
  SearchHistory({
    SearchHistoryService service = const PrefsSearchHistoryService(),
  }) : _service = service;

  /// How many searches are kept.
  static const int maxItems = 8;

  final SearchHistoryService _service;

  String? _userId;
  List<String> _items = const <String>[];

  /// Recent searches, newest first.
  List<String> get items => _items;

  /// Shows the saved searches of [userId], or none for null (logged out).
  Future<void> loadFor(String? userId) async {
    if (userId == _userId) return;
    _userId = userId;
    // Never show the previous user's list, not even while loading.
    _items = const <String>[];
    notifyListeners();
    if (userId == null) return;
    final List<String> saved = await _service.load(userId);
    // Another user may have logged in while this one was loading.
    if (_userId != userId) return;
    _items = clean(saved);
    notifyListeners();
  }

  /// Puts [query] at the top of the list. An earlier search with the same
  /// words (ignoring case and Turkish letter marks) moves up instead of
  /// appearing twice.
  Future<void> add(String query) {
    final String search = query.trim();
    if (search.isEmpty) return Future<void>.value();
    return _change(<String>[search, ..._items]);
  }

  /// Removes one search from the list.
  Future<void> remove(String query) {
    final String key = TurkishText.fold(query.trim());
    return _change(<String>[
      for (final String item in _items)
        if (TurkishText.fold(item) != key) item,
    ]);
  }

  /// Removes every search.
  Future<void> clear() => _change(const <String>[]);

  Future<void> _change(List<String> next) async {
    final String? userId = _userId;
    if (userId == null) return;
    _items = clean(next);
    notifyListeners();
    await _service.save(userId, _items);
  }

  /// Saved data made safe to show: trimmed, without empty entries or
  /// repeats, and at most [maxItems] long. The first copy of a repeat
  /// (the newest) is kept.
  static List<String> clean(Iterable<String> searches) {
    final Set<String> seen = <String>{};
    final List<String> result = <String>[];
    for (final String raw in searches) {
      final String search = raw.trim();
      if (search.isEmpty || !seen.add(TurkishText.fold(search))) continue;
      result.add(search);
      if (result.length == maxItems) break;
    }
    return List<String>.unmodifiable(result);
  }
}
