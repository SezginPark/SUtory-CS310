import 'package:flutter_test/flutter_test.dart';
import 'package:sutory/models/app_user.dart';
import 'package:sutory/models/club_event.dart';
import 'package:sutory/models/community.dart';
import 'package:sutory/state/app_state.dart';

import 'fakes/sample_data.dart';
import 'fakes/fake_community.dart';

/// AppState together with a fake Firestore for communities: after login
/// the communities, members and join requests are loaded from there, and
/// every Join, Leave and admin action is saved with the user's id.
void main() {
  AppUser user(String id) => AppUser(
    id: id,
    username: id,
    email: '$id@sabanciuniv.edu',
    joinedAt: DateTime(2026, 12, 18),
  );
  final AppUser me = user('uid_me');
  final AppUser other = user('uid_other');

  late FakeCommunityService service;
  late AppState state;

  /// Lets the stream listeners and the writes run.
  Future<void> settle() async {
    for (int i = 0; i < 10; i++) {
      await Future<void>.delayed(Duration.zero);
    }
  }

  setUp(() {
    service = FakeCommunityService();
    state = AppState(initialData: SampleData.data(), communityService: service);
  });

  tearDown(() => state.dispose());

  Future<void> logIn(AppUser account) async {
    state.connectUser(account);
    await settle();
  }

  Community community(String id) => state.communityById(id)!;

  test('before login the sample communities stay and nothing is saved', () {
    expect(state.communitiesStatus, LoadStatus.ready);
    expect(state.communities, hasLength(SampleData.communities().length));
    state.toggleJoin('c_events');
    expect(service.docs, isEmpty);
  });

  test('after login the communities come from the database', () async {
    state.connectUser(me);
    expect(state.communitiesStatus, LoadStatus.loading);
    await settle();

    expect(state.communitiesStatus, LoadStatus.ready);
    expect(state.communities, hasLength(SampleData.communities().length));
    expect(community('c_events').isJoined, isFalse);
  });

  test('the user who fills the database runs the sample clubs', () async {
    await logIn(me);

    expect(state.isAdminOf('c_debate'), isTrue);
    expect(community('c_debate').isJoined, isTrue);
    expect(service.adminsOf('c_debate'), contains(me.id));
    expect(service.adminsOf('c_debate'), isNot(contains('u_night_owl')));
  });

  test('Join and Leave are saved with the user id', () async {
    await logIn(me);

    expect(await state.toggleJoin('c_events'), isNull);
    await settle();
    expect(service.membersOf('c_events'), contains(me.id));
    expect(service.memberCountOf('c_events'), 911);
    expect(community('c_events').isJoined, isTrue);
    expect(community('c_events').memberCount, 911);

    expect(await state.toggleJoin('c_events'), isNull);
    await settle();
    expect(service.membersOf('c_events'), isNot(contains(me.id)));
    expect(community('c_events').memberCount, 910);
  });

  test('every user sees their own joined communities', () async {
    await logIn(me);
    await state.toggleJoin('c_events');
    await settle();

    final AppState otherPhone = AppState(
      initialData: SampleData.data(),
      communityService: service,
    );
    addTearDown(otherPhone.dispose);
    otherPhone.connectUser(other);
    await settle();

    expect(otherPhone.communityById('c_events')!.isJoined, isFalse);
    // The member count is shared by everyone.
    expect(otherPhone.communityById('c_events')!.memberCount, 911);
    // And the other phone sees the change right away.
    await otherPhone.toggleJoin('c_events');
    await settle();
    expect(community('c_events').memberCount, 912);
  });

  test(
    'a private community gets a join request that an admin accepts',
    () async {
      await logIn(me);
      final AppState otherPhone = AppState(
        initialData: SampleData.data(),
        communityService: service,
      );
      addTearDown(otherPhone.dispose);
      otherPhone.connectUser(other);
      await settle();

      // The other user asks to join the Debate Society, which I run.
      await otherPhone.toggleJoin('c_debate');
      await settle();
      expect(service.requestsOf('c_debate'), contains(other.id));
      expect(otherPhone.communityById('c_debate')!.isRequested, isTrue);
      expect(
        state.joinRequests('c_debate').map((AppUser u) => u.id),
        contains(other.id),
      );

      state.answerJoinRequest('c_debate', other.id, accept: true);
      await settle();
      expect(service.membersOf('c_debate'), contains(other.id));
      expect(service.requestsOf('c_debate'), isNot(contains(other.id)));
      expect(otherPhone.communityById('c_debate')!.isJoined, isTrue);
      expect(otherPhone.communityById('c_debate')!.canSeePosts, isTrue);

      // Make them an admin, then take it back and remove them.
      state.setAdmin('c_debate', other.id, admin: true);
      await settle();
      expect(service.adminsOf('c_debate'), contains(other.id));
      expect(otherPhone.isAdminOf('c_debate'), isTrue);
      state.setAdmin('c_debate', other.id, admin: false);
      await settle();
      state.removeMember('c_debate', other.id);
      await settle();
      expect(service.membersOf('c_debate'), isNot(contains(other.id)));
      expect(otherPhone.communityById('c_debate')!.isJoined, isFalse);
    },
  );

  test('a declined request is removed', () async {
    await logIn(me);
    final AppState otherPhone = AppState(
      initialData: SampleData.data(),
      communityService: service,
    );
    addTearDown(otherPhone.dispose);
    otherPhone.connectUser(other);
    await settle();
    await otherPhone.toggleJoin('c_debate');
    await settle();

    state.answerJoinRequest('c_debate', other.id, accept: false);
    await settle();
    expect(service.requestsOf('c_debate'), isNot(contains(other.id)));
    expect(service.membersOf('c_debate'), isNot(contains(other.id)));
    expect(otherPhone.communityById('c_debate')!.isRequested, isFalse);
  });

  test('a failed Join is undone and returns the message', () async {
    await logIn(me);
    service.failNextWrite = 'No connection.';

    expect(await state.toggleJoin('c_events'), 'No connection.');
    expect(community('c_events').isJoined, isFalse);
    expect(community('c_events').memberCount, 910);
    expect(service.membersOf('c_events'), isNot(contains(me.id)));
  });

  test('a loading error can be retried', () async {
    service.failLoading = 'No connection.';
    await logIn(me);
    expect(state.communitiesStatus, LoadStatus.error);
    expect(state.communitiesError, 'No connection.');

    service.failLoading = null;
    state.reloadCommunities();
    await settle();
    expect(state.communitiesStatus, LoadStatus.ready);
    expect(state.communities, isNotEmpty);
  });

  test('only the first user runs the sample clubs', () async {
    await logIn(me);
    final AppState otherPhone = AppState(
      initialData: SampleData.data(),
      communityService: service,
    );
    addTearDown(otherPhone.dispose);
    otherPhone.connectUser(other);
    await settle();
    // The second user is not an admin of the sample clubs.
    expect(otherPhone.isAdminOf('c_debate'), isFalse);
  });

  test('search finds communities loaded from the database', () async {
    await logIn(me);
    expect(state.searchCommunities('lost').single.id, 'c_lost_found');
  });

  group('Community map', () {
    test('toMap and fromMap keep the fields', () {
      const Community original = Community(
        id: 'c_x',
        name: 'Chess',
        description: 'Weekly games',
        memberCount: 42,
        isOfficial: true,
        isPrivate: true,
        adminIds: <String>['u1'],
        memberIds: <String>['u1', 'u2'],
        requestIds: <String>['u3'],
      );
      final Map<String, dynamic> map = original.toMap();
      expect(map.containsKey('isJoined'), isFalse);

      final Community asU2 = Community.fromMap('c_x', map, currentUserId: 'u2');
      expect(asU2.name, 'Chess');
      expect(asU2.description, 'Weekly games');
      expect(asU2.memberCount, 42);
      expect(asU2.isOfficial, isTrue);
      expect(asU2.isPrivate, isTrue);
      expect(asU2.adminIds, <String>['u1']);
      expect(asU2.isJoined, isTrue);
      expect(asU2.memberIds, <String>['u1']);

      final Community asU3 = Community.fromMap('c_x', map, currentUserId: 'u3');
      expect(asU3.isJoined, isFalse);
      expect(asU3.isRequested, isTrue);
      expect(asU3.requestIds, isEmpty);
    });

    test('toMap can add the current user to the lists', () {
      const Community joined = Community(
        id: 'c_x',
        name: 'Chess',
        description: '',
        memberCount: 1,
        isJoined: true,
      );
      expect(joined.toMap(userId: 'u9')['memberIds'], <String>['u9']);
    });

    test('missing or wrong fields do not crash', () {
      final Community empty = Community.fromMap('c_y', null);
      expect(empty.name, 'c_y');
      expect(empty.memberCount, 0);
      expect(empty.adminIds, isEmpty);
      expect(empty.isJoined, isFalse);

      final Community wrong = Community.fromMap('c_z', <String, dynamic>{
        'name': 5,
        'memberCount': -3,
        'adminIds': 'u1',
        'memberIds': <Object?>['u1', 7, null],
        'isPrivate': 'yes',
      }, currentUserId: 'u1');
      expect(wrong.memberCount, 0);
      expect(wrong.adminIds, isEmpty);
      expect(wrong.isJoined, isTrue);
      expect(wrong.isPrivate, isFalse);
    });
  });

  test('an empty database shows no communities, not the sample ones', () async {
    service = FakeCommunityService(empty: true);
    final AppState fresh = AppState(communityService: service);
    addTearDown(fresh.dispose);
    expect(fresh.communities, isEmpty);
    expect(fresh.posts(), isEmpty);

    fresh.connectUser(me);
    await settle();
    expect(fresh.communitiesStatus, LoadStatus.ready);
    expect(fresh.communities, isEmpty);
    expect(service.docs, isEmpty);
  });

  group('club events', () {
    test('come from the database with who is going', () async {
      await logIn(me);
      final ClubEvent arduino = state.eventById('e_arduino')!;
      expect(arduino.goingCount, 23);
      expect(arduino.isGoing, isFalse);
    });

    test("I'm going is saved on the event for everyone", () async {
      await logIn(me);
      state.toggleGoing('e_arduino');
      await settle();
      expect(service.goingTo('e_arduino'), contains(me.id));

      final AppState otherPhone = AppState(communityService: service);
      addTearDown(otherPhone.dispose);
      otherPhone.connectUser(other);
      await settle();
      expect(otherPhone.eventById('e_arduino')!.goingCount, 24);
      expect(otherPhone.eventById('e_arduino')!.isGoing, isFalse);
    });

    test('a club admin creates an event that others see', () async {
      await logIn(me);
      expect(state.isAdminOf('c_robotics'), isTrue);
      final ClubEvent? event = state.addEvent(
        communityId: 'c_robotics',
        title: 'Soldering night',
        place: 'FENS L045',
        startsAt: DateTime.now().add(const Duration(days: 3)),
      );
      await settle();
      expect(service.eventDocs[event!.id]!['createdBy'], me.id);

      final AppState otherPhone = AppState(communityService: service);
      addTearDown(otherPhone.dispose);
      otherPhone.connectUser(other);
      await settle();
      expect(
        otherPhone.events('c_robotics').map((ClubEvent e) => e.title),
        contains('Soldering night'),
      );
      // Not an admin: cannot add events.
      expect(
        otherPhone.addEvent(
          communityId: 'c_robotics',
          title: 'Fake',
          place: 'X',
          startsAt: DateTime.now().add(const Duration(days: 1)),
        ),
        isNull,
      );
    });

    test('event maps keep their fields', () {
      final DateTime at = DateTime(2026, 12, 24, 18, 30);
      final ClubEvent event = ClubEvent.fromMap('e1', <String, dynamic>{
        'communityId': 'c_film',
        'title': 'Screening',
        'place': 'FASS',
        'startsAt': at,
        'goingIds': <String>['a', 'b', 'me'],
      }, currentUserId: 'me');
      expect(event.title, 'Screening');
      expect(event.startsAt, at);
      expect(event.goingCount, 2);
      expect(event.isGoing, isTrue);
      expect(event.going, 3);
      expect(event.toMap()['communityId'], 'c_film');

      final ClubEvent empty = ClubEvent.fromMap('e2', null);
      expect(empty.title, '');
      expect(empty.goingCount, 0);
    });
  });
}
