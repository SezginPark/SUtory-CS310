/// The SUtory admin account. It signs in with this email and a password
/// set by the project owners, and does not need to verify the email (the
/// address has no mailbox). The admin is an app moderator: the Admin panel
/// is their Home tab, where they see every report as it comes in, remove
/// any post, comment or community and ban users. firestore.rules gives the
/// same email the same rights.
abstract final class AppAdmin {
  static const String email = 'admin.fatih@sabanciuniv.edu';

  /// Whether [address] is the admin account's email.
  static bool isAdminEmail(String address) =>
      address.trim().toLowerCase() == email;
}
