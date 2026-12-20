import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sutory/models/app_user.dart';
import 'package:sutory/screens/edit_profile_screen.dart';
import 'package:sutory/state/settings_controller.dart';
import 'package:sutory/theme/app_theme.dart';
import 'package:sutory/widgets/christmas_decorations.dart';
import 'package:sutory/widgets/user_avatar.dart';

import 'fakes/fake_image_service.dart';
import 'widget_test.dart' show logIn, pumpApp, testApp;

/// Opens the Profile tab and then Edit profile.
Future<void> openEditProfile(WidgetTester tester) async {
  await tester.tap(find.byIcon(Icons.person_outline));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Edit profile'));
  await tester.pumpAndSettle();
  expect(find.byType(EditProfileScreen), findsOneWidget);
}

/// Whether an avatar on the screen shows [photo].
Finder avatarWithPhoto(String photo) => find.byWidgetPredicate(
  (Widget widget) => widget is UserAvatar && widget.photo == photo,
);

void main() {
  setUp(() => SharedPreferences.setMockInitialValues(<String, Object>{}));

  group('AppUser bio and photo', () {
    test('are read from Firestore but not written by toMap', () {
      final AppUser user = AppUser.fromMap('u1', <String, dynamic>{
        'username': 'night_owl',
        'email': 'a@sabanciuniv.edu',
        'bio': 'CS student',
        'photo': 'data:image/png;base64,AAAA',
      });
      expect(user.bio, 'CS student');
      expect(user.photo, 'data:image/png;base64,AAAA');
      // Saving the user at login must not clear them.
      expect(user.toMap().containsKey('bio'), isFalse);
      expect(user.toMap().containsKey('photo'), isFalse);
    });

    test('are empty for older profiles', () {
      final AppUser user = AppUser.fromMap('u1', <String, dynamic>{
        'username': 'night_owl',
      });
      expect(user.bio, isEmpty);
      expect(user.photo, isEmpty);
    });
  });

  group('Edit profile', () {
    testWidgets('adds a photo and a bio to the profile', (
      WidgetTester tester,
    ) async {
      final FakeImageService images = FakeImageService();
      await pumpApp(tester, imageService: images);
      await logIn(tester);
      await openEditProfile(tester);

      await tester.tap(find.byTooltip('Change photo'));
      await tester.pumpAndSettle();
      // Profile photos are picked small.
      expect(images.lastMaxSide, EditProfileScreen.photoSize);
      expect(avatarWithPhoto(fakePhoto), findsOneWidget);

      await tester.enterText(
        find.byKey(const ValueKey<String>('bio-field')),
        'CS student, always at the IC',
      );
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(find.byType(EditProfileScreen), findsNothing);
      expect(find.text('CS student, always at the IC'), findsOneWidget);
      expect(avatarWithPhoto(fakePhoto), findsWidgets);
    });

    testWidgets('the photo can be removed again', (WidgetTester tester) async {
      await pumpApp(tester);
      await logIn(tester);
      await openEditProfile(tester);
      await tester.tap(find.byTooltip('Change photo'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Edit profile'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Remove photo'));
      await tester.pumpAndSettle();
      expect(find.text('Tap to add a profile photo'), findsOneWidget);
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(avatarWithPhoto(fakePhoto), findsNothing);
    });

    testWidgets('a bio with inappropriate words is not saved', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester);
      await logIn(tester);
      await openEditProfile(tester);

      await tester.enterText(
        find.byKey(const ValueKey<String>('bio-field')),
        'what a bastard',
      );
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.byType(EditProfileScreen), findsOneWidget);
      expect(
        find.text('Please remove inappropriate words before posting.'),
        findsOneWidget,
      );
    });
  });

  testWidgets('Christmas mode dresses the app for Christmas', (
    WidgetTester tester,
  ) async {
    // Without animations the lights stay still, so the test can settle.
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      testApp(settings: SettingsController(snowEnabled: true)),
    );
    await tester.pumpAndSettle();
    await logIn(tester);

    expect(find.byType(ChristmasLights), findsOneWidget);
    expect(find.byType(SantaHat), findsOneWidget);
    expect(find.textContaining('Merry Christmas'), findsOneWidget);
    final BuildContext context = tester.element(find.byType(ChristmasLights));
    expect(context.palette.accent, AppPalette.christmasLight.accent);
  });

  testWidgets('without Christmas mode the app looks as usual', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester);
    await logIn(tester);
    expect(find.byType(ChristmasLights), findsNothing);
    expect(find.byType(SantaHat), findsNothing);
    expect(find.textContaining('Merry Christmas'), findsNothing);
  });
}
