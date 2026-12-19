import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

/// Lets the phone get push notifications. The app uses
/// [FirebasePushService]; tests leave it out.
abstract class PushService {
  /// Asks for permission to show notifications and saves this phone's
  /// address (token) to the profile of [userId], so the Cloud Function in
  /// `functions/` knows where to send them.
  Future<void> register(String userId);
}

/// Opens what a tapped push notification is about. [notificationId] is
/// null for pushes sent before the app knew about it.
typedef OpenFromPush = void Function(String postId, String? notificationId);

/// [PushService] backed by Firebase Cloud Messaging. The token is saved as
/// `fcmToken` in `users/{userId}`.
class FirebasePushService implements PushService {
  FirebasePushService({this.onOpen});

  /// Called when the user taps a push notification, whether the app was
  /// in the background or closed.
  final OpenFromPush? onOpen;

  StreamSubscription<String>? _tokenRefresh;
  StreamSubscription<RemoteMessage>? _opened;

  @override
  Future<void> register(String userId) async {
    final FirebaseMessaging messaging = FirebaseMessaging.instance;

    // Taps are handled only after login, so the post can be loaded.
    _opened ??= FirebaseMessaging.onMessageOpenedApp.listen(_open);
    final RemoteMessage? launch = await messaging.getInitialMessage();
    if (launch != null) _open(launch);

    final NotificationSettings settings = await messaging.requestPermission();
    if (settings.authorizationStatus == AuthorizationStatus.denied) return;

    final String? token = await messaging.getToken();
    if (token != null) await _saveToken(userId, token);

    // The token can change, e.g. after the app data is cleared.
    await _tokenRefresh?.cancel();
    _tokenRefresh = messaging.onTokenRefresh.listen(
      (String token) => _saveToken(userId, token),
    );
  }

  void _open(RemoteMessage message) {
    final Object? postId = message.data['postId'];
    final Object? notificationId = message.data['notificationId'];
    if (postId is! String || postId.isEmpty) return;
    onOpen?.call(postId, notificationId is String ? notificationId : null);
  }

  Future<void> _saveToken(String userId, String token) {
    return FirebaseFirestore.instance.collection('users').doc(userId).set(
      <String, Object?>{'fcmToken': token},
      SetOptions(merge: true),
    );
  }
}
