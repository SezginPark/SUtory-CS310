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

/// [PushService] backed by Firebase Cloud Messaging. The token is saved as
/// `fcmToken` in `users/{userId}`.
class FirebasePushService implements PushService {
  StreamSubscription<String>? _tokenRefresh;

  @override
  Future<void> register(String userId) async {
    final FirebaseMessaging messaging = FirebaseMessaging.instance;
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

  Future<void> _saveToken(String userId, String token) {
    return FirebaseFirestore.instance.collection('users').doc(userId).set(
      <String, Object?>{'fcmToken': token},
      SetOptions(merge: true),
    );
  }
}
