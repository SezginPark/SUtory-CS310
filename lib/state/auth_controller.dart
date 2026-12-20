import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/app_user.dart';
import '../services/auth_service.dart';
import '../services/user_service.dart';
import '../utils/app_admin.dart';

/// Where the user is in the login flow.
enum AuthStatus {
  /// Waiting for Firebase to say whether someone is signed in, or loading
  /// the signed-in user's profile.
  loading,

  /// Nobody is signed in: show Login.
  signedOut,

  /// Signed in, but the email address is not verified yet.
  needsVerification,

  /// Signed in and verified, with the profile loaded: show the app.
  signedIn,

  /// Signed in, but an app moderator banned this account: the app shows
  /// only a message and Log out.
  banned,

  /// Signed in, but the profile could not be loaded (e.g. no internet).
  error,
}

/// Shared login state, provided to the whole app with Provider. Screens
/// call its methods; it talks to Firebase only through [AuthService] and
/// [UserService].
class AuthController extends ChangeNotifier {
  AuthController({
    required AuthService authService,
    required UserService userService,
  }) : _authService = authService,
       _userService = userService {
    _subscription = _authService.accountChanges().listen(_onAccountChanged);
  }

  final AuthService _authService;
  final UserService _userService;
  late final StreamSubscription<AuthAccount?> _subscription;

  /// Listens to the ban list while a user is signed in, so a ban (or the
  /// end of one) takes effect right away, not only at the next login.
  StreamSubscription<Set<String>>? _banSubscription;
  String? _banWatchUid;

  AuthStatus _status = AuthStatus.loading;
  AuthAccount? _account;
  AppUser? _profile;
  String? _errorMessage;

  /// Username typed on Sign Up, kept until the profile is saved, in case
  /// saving it failed the first time.
  String? _pendingUsername;

  AuthStatus get status => _status;

  /// The signed-in account, or null.
  AuthAccount? get account => _account;

  /// Firebase id of the signed-in user. Data that belongs to the user is
  /// stored with this id.
  String? get uid => _account?.uid;

  /// The signed-in user's profile from Firestore. Set once [status] is
  /// [AuthStatus.signedIn].
  AppUser? get profile => _profile;

  /// Message for [AuthStatus.error].
  String? get errorMessage => _errorMessage;

  /// Logs in. Throws an [AuthException] with a readable message on failure.
  Future<void> signIn({required String email, required String password}) async {
    final AuthAccount account = await _authService.signIn(
      email: email.trim().toLowerCase(),
      password: password,
    );
    await _onAccountChanged(account);
  }

  /// Creates the account, saves the profile and sends the verification
  /// email. Throws an [AuthException] with a readable message on failure.
  Future<void> signUp({
    required String username,
    required String email,
    required String password,
  }) async {
    final AuthAccount account = await _authService.signUp(
      email: email.trim().toLowerCase(),
      password: password,
    );
    _pendingUsername = username.trim();
    try {
      await _userService.saveUser(_newProfile(account));
      _pendingUsername = null;
    } catch (_) {
      // The profile is saved again after the email is verified.
    }
    await _authService.sendEmailVerification();
    await _onAccountChanged(account);
  }

  /// Sends a "reset your password" link to [email] (Forgot password? on
  /// the login screen).
  Future<void> sendPasswordReset(String email) {
    return _authService.sendPasswordReset(email);
  }

  /// Sends the verification email again.
  Future<void> resendVerificationEmail() {
    return _authService.sendEmailVerification();
  }

  /// Checks with Firebase whether the email was verified in the meantime.
  /// Returns true and opens the app if it was.
  Future<bool> checkEmailVerified() async {
    final AuthAccount? account = await _authService.reload();
    await _onAccountChanged(account);
    return account?.emailVerified ?? false;
  }

  /// Tries to load the profile again after an error.
  Future<void> retry() => _onAccountChanged(_account);

  Future<void> signOut() async {
    _stopBanWatch();
    await _authService.signOut();
    _account = null;
    _profile = null;
    _setStatus(AuthStatus.signedOut);
  }

  Future<void> _onAccountChanged(AuthAccount? account) async {
    _account = account;
    if (account == null) {
      _stopBanWatch();
      _profile = null;
      _setStatus(AuthStatus.signedOut);
      return;
    }
    if (_banWatchUid != null && _banWatchUid != account.uid) _stopBanWatch();
    // The admin account's address has no mailbox, so it is never verified.
    if (!account.emailVerified && !AppAdmin.isAdminEmail(account.email)) {
      _setStatus(AuthStatus.needsVerification);
      return;
    }
    // Already loaded for this user: nothing to do.
    if (_status == AuthStatus.signedIn && _profile?.id == account.uid) return;

    _setStatus(AuthStatus.loading);
    try {
      if (!AppAdmin.isAdminEmail(account.email) &&
          await _userService.isBanned(account.uid)) {
        if (_account?.uid != account.uid) return;
        _profile = null;
        _setStatus(AuthStatus.banned);
        _watchOwnBan(account);
        return;
      }
      AppUser? profile = await _userService.getUser(account.uid);
      if (profile == null) {
        profile = _newProfile(account);
        await _userService.saveUser(profile);
        _pendingUsername = null;
      }
      // Ignore the result if the user signed out while it was loading.
      if (_account?.uid != account.uid) return;
      _profile = profile;
      _errorMessage = null;
      _setStatus(AuthStatus.signedIn);
      _watchOwnBan(account);
    } catch (_) {
      if (_account?.uid != account.uid) return;
      _errorMessage =
          'Could not load your profile. Check your connection and try again.';
      _setStatus(AuthStatus.error);
    }
  }

  AppUser _newProfile(AuthAccount account) {
    return AppUser(
      id: account.uid,
      username: _pendingUsername ?? _usernameFromEmail(account.email),
      email: account.email,
      joinedAt: DateTime.now(),
    );
  }

  /// "night.owl@sabanciuniv.edu" -> "night_owl".
  static String _usernameFromEmail(String email) {
    final String name = email.split('@').first;
    final String cleaned = name.replaceAll(RegExp(r'[^a-zA-Z0-9_]'), '_');
    return cleaned.isEmpty ? 'user' : cleaned;
  }

  /// Starts listening to the ban list for [account]. When a moderator bans
  /// the signed-in user, the status becomes [AuthStatus.banned] at once
  /// (the app then shows the ban screen); when the ban is lifted, the
  /// profile is loaded again and the app opens. The admin account cannot be
  /// banned.
  void _watchOwnBan(AuthAccount account) {
    if (AppAdmin.isAdminEmail(account.email)) return;
    if (_banWatchUid == account.uid && _banSubscription != null) return;
    _stopBanWatch();
    _banWatchUid = account.uid;
    _banSubscription = _userService.watchBannedUserIds().listen(
      (Set<String> bannedIds) {
        if (_account?.uid != account.uid) return;
        final bool banned = bannedIds.contains(account.uid);
        if (banned && _status == AuthStatus.signedIn) {
          _profile = null;
          _setStatus(AuthStatus.banned);
        } else if (!banned && _status == AuthStatus.banned) {
          unawaited(_onAccountChanged(account));
        }
      },
      // Without the list the check at login still applies.
      onError: (Object error) {},
    );
  }

  void _stopBanWatch() {
    _banSubscription?.cancel();
    _banSubscription = null;
    _banWatchUid = null;
  }

  void _setStatus(AuthStatus status) {
    _status = status;
    notifyListeners();
  }

  @override
  void dispose() {
    _subscription.cancel();
    _stopBanWatch();
    super.dispose();
  }
}
