import 'package:flutter_test/flutter_test.dart';
import 'package:sutory/models/app_user.dart';
import 'package:sutory/services/auth_service.dart';
import 'package:sutory/state/auth_controller.dart';

import 'fakes/fake_auth.dart';

void main() {
  late FakeAuthService authService;
  late FakeUserService userService;
  late AuthController auth;

  setUp(() {
    authService = FakeAuthService();
    userService = FakeUserService();
    auth = AuthController(authService: authService, userService: userService);
  });

  tearDown(() => auth.dispose());

  test('starts signed out when nobody is logged in', () async {
    await pumpEventQueue();
    expect(auth.status, AuthStatus.signedOut);
    expect(auth.uid, isNull);
  });

  test('sign up saves the profile and waits for email verification', () async {
    await auth.signUp(
      username: 'new_student',
      email: 'New.Student@SabanciUniv.edu',
      password: 'secret123',
    );

    expect(auth.status, AuthStatus.needsVerification);
    expect(authService.verificationEmailsSent, 1);
    final AppUser saved = userService.users[auth.uid]!;
    expect(saved.username, 'new_student');
    expect(saved.email, 'new.student@sabanciuniv.edu');
  });

  test('verifying the email signs the user in with their profile', () async {
    await auth.signUp(
      username: 'new_student',
      email: 'new.student@sabanciuniv.edu',
      password: 'secret123',
    );

    expect(await auth.checkEmailVerified(), isTrue);
    expect(auth.status, AuthStatus.signedIn);
    expect(auth.profile!.username, 'new_student');
  });

  test('logging in creates a profile if there is none yet', () async {
    await auth.signIn(email: 'night.owl@sabanciuniv.edu', password: 'x1234');

    expect(auth.status, AuthStatus.signedIn);
    expect(auth.profile!.username, 'night_owl');
    expect(userService.users.containsKey(auth.uid), isTrue);
  });

  test('a wrong password throws a readable error', () async {
    expect(
      () => auth.signIn(
        email: 'student@sabanciuniv.edu',
        password: fakeWrongPassword,
      ),
      throwsA(
        isA<AuthException>().having(
          (AuthException e) => e.message,
          'message',
          'Wrong email or password.',
        ),
      ),
    );
  });

  test('signing up twice with the same email fails', () async {
    await auth.signUp(
      username: 'first',
      email: 'twice@sabanciuniv.edu',
      password: 'secret123',
    );
    await auth.signOut();

    expect(
      () => auth.signUp(
        username: 'second',
        email: 'twice@sabanciuniv.edu',
        password: 'secret123',
      ),
      throwsA(isA<AuthException>()),
    );
  });

  test('log out clears the user', () async {
    await auth.signIn(email: 'student@sabanciuniv.edu', password: 'x1234');
    await auth.signOut();

    expect(auth.status, AuthStatus.signedOut);
    expect(auth.profile, isNull);
    expect(auth.uid, isNull);
  });

  test('Firebase error codes become clear messages', () {
    expect(
      FirebaseAuthService.messageFor('email-already-in-use'),
      'An account with this email already exists. Try logging in.',
    );
    expect(
      FirebaseAuthService.messageFor('weak-password'),
      'This password is too weak. Use at least 6 characters.',
    );
    expect(
      FirebaseAuthService.messageFor('invalid-credential'),
      'Wrong email or password.',
    );
    expect(
      FirebaseAuthService.messageFor('something-new'),
      'Something went wrong. Please try again.',
    );
  });

  test('user maps survive missing and wrongly typed fields', () {
    final AppUser user = AppUser.fromMap('u1', <String, dynamic>{
      'username': 42,
      'karma': '7',
    });
    expect(user.id, 'u1');
    expect(user.username, 'user');
    expect(user.email, '');
    expect(user.karma, 0);

    final AppUser original = AppUser(
      id: 'u2',
      username: 'night_owl',
      email: 'night.owl@sabanciuniv.edu',
      joinedAt: DateTime(2026, 10, 5),
      karma: 128,
    );
    final AppUser copy = AppUser.fromMap('u2', original.toMap());
    expect(copy.username, original.username);
    expect(copy.email, original.email);
    expect(copy.joinedAt, original.joinedAt);
    expect(copy.karma, 128);
  });

  test('a ban while signed in takes effect right away', () async {
    await auth.signIn(email: 'a@sabanciuniv.edu', password: 'secret123');
    await pumpEventQueue();
    expect(auth.status, AuthStatus.signedIn);
    final String uid = auth.uid!;

    await userService.setBanned(uid, true, byUid: 'uid_admin');
    await pumpEventQueue();
    expect(auth.status, AuthStatus.banned);
    expect(auth.profile, isNull);

    await userService.setBanned(uid, false, byUid: 'uid_admin');
    await pumpEventQueue();
    expect(auth.status, AuthStatus.signedIn);
    expect(auth.profile?.id, uid);
  });

  test('a ban of another user changes nothing', () async {
    await auth.signIn(email: 'a@sabanciuniv.edu', password: 'secret123');
    await pumpEventQueue();
    await userService.setBanned('uid_someone_else', true, byUid: 'uid_admin');
    await pumpEventQueue();
    expect(auth.status, AuthStatus.signedIn);
  });
}
