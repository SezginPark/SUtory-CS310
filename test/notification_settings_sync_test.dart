import 'package:flutter_test/flutter_test.dart';
import 'package:sutory/models/app_notification.dart';
import 'package:sutory/models/app_user.dart';
import 'package:sutory/state/app_state.dart';

import 'fakes/fake_auth.dart';
import 'fakes/fake_post_service.dart';
import 'fakes/sample_data.dart';

/// The notification types a user turns off are saved with the user, so they
/// stay off after a restart and on another phone.
void main() {
  final AppUser me = AppUser(
    id: 'uid_me',
    username: 'melih',
    email: 'melih@sabanciuniv.edu',
    joinedAt: DateTime(2026, 12, 19),
  );

  late FakeUserService users;

  /// Lets the stream listeners and the writes run.
  Future<void> settle() async {
    for (int i = 0; i < 10; i++) {
      await Future<void>.delayed(Duration.zero);
    }
  }

  setUp(() => users = FakeUserService());

  /// A new phone (or the app opened again) where the user logs in.
  Future<AppState> phone() async {
    final AppState state = AppState(
      initialData: SampleData.data(),
      postService: FakePostService(),
      userService: users,
    );
    addTearDown(state.dispose);
    state.connectUser(me);
    await settle();
    return state;
  }

  test('turned-off types are saved with the user', () async {
    final AppState state = await phone();
    state.setNotificationTypeEnabled(NotificationType.upvote, false);
    state.setNotificationTypeEnabled(NotificationType.event, false);
    await settle();
    expect(users.muted[me.id], <String>['upvote', 'event']);
  });

  test('they are still off after a restart', () async {
    final AppState first = await phone();
    first.setNotificationTypeEnabled(NotificationType.comment, false);
    await settle();

    final AppState again = await phone();
    expect(again.isNotificationTypeEnabled(NotificationType.comment), isFalse);
    expect(again.isNotificationTypeEnabled(NotificationType.reply), isTrue);
  });

  test('turning a type back on saves that too', () async {
    users.muted[me.id] = <String>['comment', 'reply'];
    final AppState state = await phone();
    expect(state.isNotificationTypeEnabled(NotificationType.comment), isFalse);

    state.setNotificationTypeEnabled(NotificationType.comment, true);
    await settle();
    expect(users.muted[me.id], <String>['reply']);
    expect(state.isNotificationTypeEnabled(NotificationType.comment), isTrue);
  });

  test('names from a newer version of the app are skipped', () async {
    users.muted[me.id] = <String>['mention', 'upvote'];
    final AppState state = await phone();
    for (final NotificationType type in NotificationType.values) {
      expect(
        state.isNotificationTypeEnabled(type),
        type != NotificationType.upvote,
        reason: type.name,
      );
    }
  });

  test('nothing is saved before login', () async {
    final AppState state = AppState(
      initialData: SampleData.data(),
      postService: FakePostService(),
      userService: users,
    );
    addTearDown(state.dispose);
    state.setNotificationTypeEnabled(NotificationType.upvote, false);
    await settle();
    expect(users.muted, isEmpty);
    expect(state.isNotificationTypeEnabled(NotificationType.upvote), isFalse);
  });
}
