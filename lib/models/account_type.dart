/// Who a SUtory account belongs to. It is worked out from the email
/// address, so nobody has to pick it by hand.
enum AccountType {
  student('Student'),
  alumni('Alumni');

  const AccountType(this.label);

  final String label;

  /// Sabancı University email domains and the account type each one gives.
  /// Students sign up with @sabanciuniv.edu and graduates with their alumni
  /// address. If the university starts using another domain, adding it here
  /// is enough.
  static const Map<String, AccountType> domains = <String, AccountType>{
    'sabanciuniv.edu': AccountType.student,
    'alumni.sabanciuniv.edu': AccountType.alumni,
  };

  /// The account type for [email], or null when it is not a Sabancı
  /// University address (wrong domain, no name before the @, spaces...).
  static AccountType? fromEmail(String email) {
    final String text = email.trim().toLowerCase();
    final int at = text.indexOf('@');
    if (at <= 0 || at != text.lastIndexOf('@') || text.contains(' ')) {
      return null;
    }
    return domains[text.substring(at + 1)];
  }
}
