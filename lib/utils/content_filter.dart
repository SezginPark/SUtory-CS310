/// Catches inappropriate words in a post or comment before it is sent, so
/// they never reach the other users. It works on the phone with a word
/// list, in English and Turkish.
///
/// The text is compared in a simple form: lower case, Turkish letters
/// written without dots and cedillas (ş -> s), and common look-alike
/// symbols turned back into letters (0 -> o, @ -> a), so "Ş1KT1R" is
/// caught as well.
class ContentFilter {
  ContentFilter._();

  /// Shown under the field or in a snack bar when the text is blocked.
  static const String message =
      'Please remove inappropriate words before posting.';

  /// Blocked when they are a whole word. Short words are only matched as
  /// whole words, because they also appear inside normal words.
  static const Set<String> _words = <String>{
    // English
    'shit', 'shitty', 'bullshit', 'bitch', 'bitches', 'dick', 'dickhead',
    'cunt', 'asshole', 'bastard', 'slut', 'whore', 'pussy', 'retard',
    // Turkish
    'amk', 'aq', 'pic', 'sik', 'sikik', 'sikerim', 'sikeyim', 'gotveren',
    'ibne', 'kahpe', 'pezevenk', 'yavsak', 'amina', 'amcik', 'gavat',
    'serefsiz', 'kaltak',
  };

  /// Blocked anywhere inside a word ("fucking", "motherfucker").
  static const Set<String> _stems = <String>{
    'fuck',
    'siktir',
    'orospu',
    'yarrak',
  };

  static const Map<String, String> _lookAlikes = <String, String>{
    'ı': 'i', 'ş': 's', 'ğ': 'g', 'ç': 'c', 'ö': 'o', 'ü': 'u', 'â': 'a',
    '0': 'o', '1': 'i', '3': 'e', '4': 'a', '5': 's', '7': 't', '@': 'a',
    r'$': 's',
  };

  /// Whether [text] contains a blocked word.
  static bool isInappropriate(String text) => blockedWordIn(text) != null;

  /// The first blocked word in [text] in its simple form, or null if the
  /// text is clean.
  static String? blockedWordIn(String text) {
    for (final String word in _wordsOf(text)) {
      if (_words.contains(word)) return word;
      for (final String stem in _stems) {
        if (word.contains(stem)) return stem;
      }
    }
    return null;
  }

  /// The words of [text] in their simple form.
  static Iterable<String> _wordsOf(String text) {
    // Turkish capital İ becomes "i̇" with toLowerCase, so map it first.
    final String lower = text
        .replaceAll('İ', 'i')
        .replaceAll('I', 'ı')
        .toLowerCase();
    final StringBuffer simple = StringBuffer();
    for (final String char in lower.split('')) {
      simple.write(_lookAlikes[char] ?? char);
    }
    return simple
        .toString()
        .split(RegExp('[^a-z]+'))
        .where((String word) => word.isNotEmpty);
  }
}
