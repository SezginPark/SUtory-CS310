import 'package:flutter_test/flutter_test.dart';
import 'package:sutory/models/app_user.dart';
import 'package:sutory/models/community.dart';
import 'package:sutory/services/community_service.dart';
import 'package:sutory/state/app_state.dart';

import 'fakes/fake_auth.dart';
import 'fakes/fake_community.dart';
import 'fakes/fake_post_service.dart';
import 'fakes/sample_data.dart';

/// Things a user keeps after the app is closed: saved posts, "I'm going"
/// and the communities they created.
void main() {
  AppUser user(String id) => AppUser(
    id: id,
    username: id,
    email: '$id@sabanciuniv.edu',
    joinedAt: DateTime(2026, 12, 18),
  );
  final AppUser me = user('uid_me');

  late FakeUserService users;
  late FakeCommunityService communities;

  /// Lets the stream listeners and the writes run.
  Future<void> settle() async {
    for (int i = 0; i < 10; i++) {
      await Future<void>.delayed(Duration.zero);
    }
  }

  setUp(() {
    users = FakeUserService();
    communities = FakeCommunityService();
  });

  /// A new phone (or the app opened again) where [account] logs in.
  Future<AppState> phone(AppUser account) async {
    final AppState state = AppState(
      initialData: SampleData.data(),
      postService: FakePostService(),
      communityService: communities,
      userService: users,
    );
    addTearDown(state.dispose);
    state.connectUser(account);
    await settle();
    return state;
  }

  group('saved posts', () {
    test('are saved with the user and come back after a restart', () async {
      final AppState first = await phone(me);
      first.toggleSaved('p_resources');
      first.toggleSaved('p_calculator');
      await settle();
      expect(users.saved[me.id], <String>['p_resources', 'p_calculator']);

      final AppState again = await phone(me);
      // Most recently saved first.
      expect(again.savedPosts.map((p) => p.id), <String>[
        'p_calculator',
        'p_resources',
      ]);

      again.toggleSaved('p_resources');
      await settle();
      expect(users.saved[me.id], <String>['p_calculator']);
    });

    test('belong to one user only', () async {
      final AppState mine = await phone(me);
      mine.toggleSaved('p_resources');
      await settle();

      final AppState theirs = await phone(user('uid_other'));
      expect(theirs.savedPosts, isEmpty);
    });
  });

  group("I'm going", () {
    test('is saved and comes back after a restart', () async {
      final AppState first = await phone(me);
      expect(first.eventById('e_arduino')!.isGoing, isFalse);
      first.toggleGoing('e_arduino');
      await settle();
      expect(users.going[me.id], <String>['e_arduino']);

      final AppState again = await phone(me);
      expect(again.eventById('e_arduino')!.isGoing, isTrue);

      again.toggleGoing('e_arduino');
      await settle();
      expect(users.going[me.id], isEmpty);
    });
  });

  group('new communities', () {
    test('are saved with the creator as member and admin', () async {
      final AppState state = await phone(me);
      final Community created = await state.createCommunity(
        name: 'Photography',
        description: 'Share your campus photos',
      );
      await settle();

      expect(communities.membersOf(created.id), <String>[me.id]);
      expect(communities.adminsOf(created.id), <String>[me.id]);
      expect(communities.memberCountOf(created.id), 1);
      expect(state.communityById(created.id)!.isJoined, isTrue);

      // Another student sees it and can join.
      final AppState other = await phone(user('uid_other'));
      expect(other.communityById(created.id)!.isJoined, isFalse);
      expect(other.isAdminOf(created.id), isFalse);
    });

    test('a failed save is undone and explained', () async {
      final AppState state = await phone(me);
      final int before = state.communities.length;
      communities.failNextWrite = 'No connection.';

      await expectLater(
        state.createCommunity(name: 'Photography', description: 'Photos'),
        throwsA(
          isA<CommunityException>().having(
            (CommunityException e) => e.message,
            'message',
            'No connection.',
          ),
        ),
      );
      expect(state.communities, hasLength(before));
      expect(state.isCommunityNameTaken('Photography'), isFalse);
    });
  });
}
