import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sutory/services/search_history_service.dart';
import 'package:sutory/state/search_history.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues(<String, Object>{}));

  test('recent searches are still there after the app is reopened', () async {
    final SearchHistory history = SearchHistory();
    await history.loadFor('user1');
    await history.add('flutter');
    await history.add('  dorm laundry  ');
    expect(history.items, <String>['dorm laundry', 'flutter']);

    // A new SearchHistory reads the phone's storage again, like the next
    // launch of the app.
    final SearchHistory reopened = SearchHistory();
    await reopened.loadFor('user1');
    expect(reopened.items, <String>['dorm laundry', 'flutter']);
  });

  test('newest first, no repeats and at most 8 searches', () async {
    final SearchHistory history = SearchHistory();
    await history.loadFor('user1');
    for (int i = 1; i <= 10; i++) {
      await history.add('search $i');
    }
    expect(history.items.length, SearchHistory.maxItems);
    expect(history.items.first, 'search 10');
    expect(history.items, isNot(contains('search 2')));

    // The same words with other case or Turkish letters move to the top
    // instead of appearing twice.
    await history.add('Ayşe');
    await history.add('AYSE');
    expect(history.items.first, 'AYSE');
    expect(history.items.where((String s) => s.startsWith('Ay')), isEmpty);

    await history.add('   ');
    expect(history.items.first, 'AYSE');
  });

  test('remove and clear are saved too', () async {
    final SearchHistory history = SearchHistory();
    await history.loadFor('user1');
    await history.add('cs310');
    await history.add('chess');
    await history.remove('CS310');
    expect(history.items, <String>['chess']);

    await history.clear();
    final SearchHistory reopened = SearchHistory();
    await reopened.loadFor('user1');
    expect(reopened.items, isEmpty);
  });

  test('each user has their own list and logout hides it', () async {
    final SearchHistory history = SearchHistory();
    await history.loadFor('user1');
    await history.add('my secret search');

    // Logged out: nothing is shown and nothing new is saved.
    await history.loadFor(null);
    expect(history.items, isEmpty);
    await history.add('typed while logged out');
    expect(history.items, isEmpty);

    // Another account on the same phone starts with an empty list.
    await history.loadFor('user2');
    expect(history.items, isEmpty);

    // The first user gets their own searches back.
    await history.loadFor('user1');
    expect(history.items, <String>['my secret search']);
  });

  test('broken saved data does not crash and shows a clean list', () async {
    // A value of the wrong type (not a list) gives an empty list.
    SharedPreferences.setMockInitialValues(<String, Object>{
      PrefsSearchHistoryService.keyFor('user1'): 'not a list',
    });
    final SearchHistory broken = SearchHistory();
    await broken.loadFor('user1');
    expect(broken.items, isEmpty);

    // Empty entries and repeats in the saved list are dropped.
    SharedPreferences.setMockInitialValues(<String, Object>{
      PrefsSearchHistoryService.keyFor('user2'): <String>[
        'events',
        '',
        '   ',
        'Events',
        'chess',
      ],
    });
    final SearchHistory messy = SearchHistory();
    await messy.loadFor('user2');
    expect(messy.items, <String>['events', 'chess']);
  });
}
