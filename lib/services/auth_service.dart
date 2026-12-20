import 'package:firebase_auth/firebase_auth.dart';

/// The signed-in account as the rest of the app sees it. Screens never use
/// Firebase's `User` class directly.
class AuthAccount {
  const AuthAccount({
    required this.uid,
    required this.email,
    required this.emailVerified,
  });

  /// Firebase user id. Every document that belongs to the user is stored
  /// with this id.
  final String uid;
  final String email;

  /// Whether the user opened the link in the verification email.
  final bool emailVerified;
}

/// An error with a message that can be shown to the user as it is.
class AuthException implements Exception {
  const AuthException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Everything the app needs from the login system. The app uses
/// [FirebaseAuthService]; tests use a fake that does not need Firebase.
abstract class AuthService {
  /// Emits the current account right away and again on every sign-in and
  /// sign-out. Firebase keeps the user signed in after a restart, so the
  /// first value is the saved account if there is one.
  Stream<AuthAccount?> accountChanges();

  AuthAccount? get currentAccount;

  /// Creates the account and signs it in.
  Future<AuthAccount> signUp({required String email, required String password});

  Future<AuthAccount> signIn({required String email, required String password});

  /// Sends the "verify your email" link to the signed-in user.
  Future<void> sendEmailVerification();

  /// Asks Firebase for the latest account state, for example after the
  /// user opened the verification link.
  Future<AuthAccount?> reload();

  /// Sends a "reset your password" link to [email]. For privacy Firebase
  /// does not say whether an account with that email exists.
  Future<void> sendPasswordReset(String email);

  Future<void> signOut();
}

/// [AuthService] backed by Firebase Authentication (email and password).
class FirebaseAuthService implements AuthService {
  FirebaseAuthService({FirebaseAuth? auth}) : _authOverride = auth;

  final FirebaseAuth? _authOverride;

  FirebaseAuth get _auth => _authOverride ?? FirebaseAuth.instance;

  @override
  Stream<AuthAccount?> accountChanges() {
    return _auth.authStateChanges().map(_toAccount);
  }

  @override
  AuthAccount? get currentAccount => _toAccount(_auth.currentUser);

  @override
  Future<AuthAccount> signUp({
    required String email,
    required String password,
  }) {
    return _guard(() async {
      final UserCredential result = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      return _toAccount(result.user)!;
    });
  }

  @override
  Future<AuthAccount> signIn({
    required String email,
    required String password,
  }) {
    return _guard(() async {
      final UserCredential result = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      return _toAccount(result.user)!;
    });
  }

  @override
  Future<void> sendEmailVerification() {
    return _guard(() async {
      await _auth.currentUser?.sendEmailVerification();
    });
  }

  @override
  Future<AuthAccount?> reload() {
    return _guard(() async {
      await _auth.currentUser?.reload();
      final User? user = _auth.currentUser;
      // firestore.rules only lets verified users in. The rules see the
      // sign-in token, so it is refreshed once the email is verified.
      if (user != null && user.emailVerified) await user.getIdToken(true);
      return _toAccount(user);
    });
  }

  @override
  Future<void> sendPasswordReset(String email) {
    return _guard(() => _auth.sendPasswordResetEmail(email: email.trim()));
  }

  @override
  Future<void> signOut() => _auth.signOut();

  static AuthAccount? _toAccount(User? user) {
    if (user == null) return null;
    return AuthAccount(
      uid: user.uid,
      email: user.email ?? '',
      emailVerified: user.emailVerified,
    );
  }

  /// Runs a Firebase call and turns its errors into [AuthException]s with
  /// a readable message.
  static Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on FirebaseAuthException catch (error) {
      throw AuthException(messageFor(error.code));
    } on FirebaseException catch (error) {
      throw AuthException(messageFor(error.code));
    }
  }

  /// A message for each common Firebase Auth error code.
  static String messageFor(String code) {
    switch (code) {
      case 'invalid-email':
        return 'That email address is not valid.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
      case 'INVALID_LOGIN_CREDENTIALS':
        return 'Wrong email or password.';
      case 'email-already-in-use':
        return 'An account with this email already exists. Try logging in.';
      case 'weak-password':
        return 'This password is too weak. Use at least 6 characters.';
      case 'user-disabled':
        return 'This account has been disabled.';
      case 'too-many-requests':
        return 'Too many attempts. Wait a moment and try again.';
      case 'network-request-failed':
        return 'No internet connection. Check it and try again.';
      case 'operation-not-allowed':
        return 'Email sign-in is turned off for this app.';
      default:
        return 'Something went wrong. Please try again.';
    }
  }
}
