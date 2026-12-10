/// Language names for the book page, and whether a subtitle is in the
/// book's language. Kept in step with the admin site's
/// `admin-web/src/languages.ts`, whose phone preview follows the same rules.
library;

/// The language's name in English for a 2- or 3-letter code (ISO 639-1 or
/// 639-2, as Hardcover and Chapter's catalogue store them), or the code as
/// given when it isn't one of these.
String? languageName(String? code) {
  final c = code?.trim();
  if (c == null || c.isEmpty) return null;
  final key = _canonical(c);
  return key == null ? c : _names[key];
}

/// The 2-letter code for a 2- or 3-letter code or "english" ("en" for
/// "eng"), so one language is offered once; other values as given, trimmed.
String languageCode(String? code) {
  final c = code?.trim() ?? '';
  return c.isEmpty ? '' : _canonical(c) ?? c;
}

/// Whether [subtitle] can be shown on a book in [language] (`null`: the
/// app's English). It's hidden only when it's clearly in another language:
/// written in another alphabet, or its common words and letters say so
/// (providers sometimes store a translation's subtitle, such as "Flammen und
/// Finsternis" on an English book). A subtitle that can't be told apart is
/// shown.
bool subtitleMatchesLanguage(String subtitle, String? language) {
  final book = _canonical(language?.trim() ?? '') ?? 'en';
  final latinBook = !_nonLatinLanguages.contains(book);
  final text = subtitle.toLowerCase();
  if (latinBook && _nonLatin.hasMatch(text)) return false;
  final guess = guessLanguage(text);
  return guess == null || guess == book;
}

/// The language [text] is clearly in, judged by its common words and
/// letters, or `null` when it can't be told.
String? guessLanguage(String text) {
  final lower = text.toLowerCase();
  final words = lower.split(RegExp(r'[^\p{L}]+', unicode: true)).where((w) => w.isNotEmpty);
  final scores = <String, int>{};
  for (final MapEntry(key: lang, value: marks) in _markers.entries) {
    var score = 0;
    for (final w in words) {
      if (marks.words.contains(w)) score++;
    }
    for (final ch in marks.letters.split('')) {
      if (lower.contains(ch)) score++;
    }
    if (score > 0) scores[lang] = score;
  }
  if (scores.isEmpty) return null;
  final best = scores.values.reduce((a, b) => a > b ? a : b);
  final top = scores.entries.where((e) => e.value == best).toList();
  return top.length == 1 ? top.single.key : null;
}

String? _canonical(String code) {
  final c = code.toLowerCase();
  if (_names.containsKey(c)) return c;
  return _threeLetter[c] ?? (c == 'english' ? 'en' : null);
}

/// The language codes [languageName] knows.
Iterable<String> get knownLanguageCodes => _names.keys;

const _names = {
  'ar': 'Arabic',
  'bn': 'Bengali',
  'ca': 'Catalan',
  'cs': 'Czech',
  'da': 'Danish',
  'de': 'German',
  'el': 'Greek',
  'en': 'English',
  'es': 'Spanish',
  'fa': 'Persian',
  'fi': 'Finnish',
  'fr': 'French',
  'gu': 'Gujarati',
  'he': 'Hebrew',
  'hi': 'Hindi',
  'hu': 'Hungarian',
  'id': 'Indonesian',
  'it': 'Italian',
  'ja': 'Japanese',
  'kn': 'Kannada',
  'ko': 'Korean',
  'ml': 'Malayalam',
  'mr': 'Marathi',
  'ms': 'Malay',
  'nl': 'Dutch',
  'no': 'Norwegian',
  'pa': 'Punjabi',
  'pl': 'Polish',
  'pt': 'Portuguese',
  'ro': 'Romanian',
  'ru': 'Russian',
  'sv': 'Swedish',
  'sw': 'Swahili',
  'ta': 'Tamil',
  'te': 'Telugu',
  'th': 'Thai',
  'tr': 'Turkish',
  'uk': 'Ukrainian',
  'ur': 'Urdu',
  'vi': 'Vietnamese',
  'zh': 'Chinese',
};

const _threeLetter = {
  'ara': 'ar',
  'ben': 'bn',
  'cat': 'ca',
  'ces': 'cs',
  'cze': 'cs',
  'dan': 'da',
  'deu': 'de',
  'ger': 'de',
  'ell': 'el',
  'gre': 'el',
  'eng': 'en',
  'spa': 'es',
  'fas': 'fa',
  'per': 'fa',
  'fin': 'fi',
  'fra': 'fr',
  'fre': 'fr',
  'guj': 'gu',
  'heb': 'he',
  'hin': 'hi',
  'hun': 'hu',
  'ind': 'id',
  'ita': 'it',
  'jpn': 'ja',
  'kan': 'kn',
  'kor': 'ko',
  'mal': 'ml',
  'mar': 'mr',
  'msa': 'ms',
  'may': 'ms',
  'nld': 'nl',
  'dut': 'nl',
  'nor': 'no',
  'nob': 'no',
  'pan': 'pa',
  'pol': 'pl',
  'por': 'pt',
  'ron': 'ro',
  'rum': 'ro',
  'rus': 'ru',
  'swe': 'sv',
  'swa': 'sw',
  'tam': 'ta',
  'tel': 'te',
  'tha': 'th',
  'tur': 'tr',
  'ukr': 'uk',
  'urd': 'ur',
  'vie': 'vi',
  'zho': 'zh',
  'chi': 'zh',
};

/// Languages not written in the Latin alphabet.
const _nonLatinLanguages = {
  'ar', 'bn', 'el', 'fa', 'gu', 'he', 'hi', 'ja', 'kn', 'ko', 'ml', 'mr', //
  'pa', 'ru', 'ta', 'te', 'th', 'uk', 'ur', 'zh',
};

/// Greek, Cyrillic, Hebrew, Arabic, Indic, Thai, Japanese, Chinese, Korean.
final _nonLatin = RegExp(
  '[Ͱ-ϿЀ-ӿ֐-׿؀-ۿऀ-෿'
  '฀-๿぀-ヿ一-鿿가-힯]',
);

typedef _Marks = ({Set<String> words, String letters});

/// Common short words and letters of the languages subtitles turn up in.
/// Words that are also everyday English ("as", "do", "die", "met", "la")
/// are left out, so an English subtitle isn't taken for another language.
const Map<String, _Marks> _markers = {
  'en': (
    words: {
      'the', 'of', 'and', 'a', 'an', 'in', 'to', 'for', 'with', 'on', 'from', 'my', //
      'your', 'novel', 'story', 'book', 'tale', 'part', 'volume',
    },
    letters: '',
  ),
  'de': (
    words: {
      'und', 'der', 'das', 'des', 'dem', 'ein', 'eine', 'einer', 'mit', 'von', //
      'im', 'zum', 'zur', 'für', 'ist', 'auf', 'roman',
    },
    letters: 'äöüß',
  ),
  'fr': (
    words: {
      'et', 'le', 'les', 'des', 'du', 'un', 'une', 'au', 'aux', 'dans', 'sur', //
      'roman', 'tome',
    },
    letters: 'çèêëîïôœûÿ',
  ),
  'es': (
    words: {
      'y', 'el', 'los', 'las', 'del', 'una', 'con', 'para', 'por', 'novela', //
    },
    letters: 'ñ¿¡',
  ),
  'it': (words: {'il', 'lo', 'gli', 'di', 'della', 'delle', 'dei', 'romanzo'}, letters: 'ìò'),
  'nl': (words: {'het', 'een', 'van', 'voor', 'en', 'deel'}, letters: 'ĳ'),
  'pt': (words: {'da', 'dos', 'das', 'uma', 'com'}, letters: 'ãõ'),
};
