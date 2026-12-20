/// Upper and lower case and search matching that work for Turkish.
///
/// Dart's own `toLowerCase` and `toUpperCase` follow English rules: "I"
/// becomes "i" (Turkish: "ı"), "i" becomes "I" (Turkish: "İ") and "İ"
/// becomes "i" plus a combining dot. So searching "istanbul" would not find
/// "İstanbul". These helpers fix that.
abstract final class TurkishText {
  /// Lower case with the Turkish rules for I and İ.
  static String lower(String text) {
    return text.replaceAll('I', 'ı').replaceAll('İ', 'i').toLowerCase();
  }

  /// Upper case with the Turkish rules for i and ı.
  static String upper(String text) {
    return text.replaceAll('i', 'İ').replaceAll('ı', 'I').toUpperCase();
  }

  /// A form of [text] for searching and sorting: lower case and without
  /// the Turkish letters' marks, so "sukru" finds "Şükrü", "istanbul"
  /// finds "İstanbul" and "ILIK" finds "ılık".
  static String fold(String text) {
    final StringBuffer out = StringBuffer();
    for (final int rune in lower(text).runes) {
      final String char = String.fromCharCode(rune);
      out.write(_plain[char] ?? char);
    }
    return out.toString();
  }

  /// Whether [text] contains [query], ignoring case and the Turkish
  /// letters' marks (see [fold]).
  static bool matches(String text, String query) {
    return fold(text).contains(fold(query.trim()));
  }

  /// Letters with marks and their plain form. The combining dot (left by
  /// other code that lower-cased "İ") is dropped.
  static const Map<String, String> _plain = <String, String>{
    'ç': 'c',
    'ğ': 'g',
    'ı': 'i',
    'ö': 'o',
    'ş': 's',
    'ü': 'u',
    'â': 'a',
    'î': 'i',
    'û': 'u',
    '\u0307': '',
  };
}
