import 'package:chapter/features/catalog/domain/book_language.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('languageCode gives one code per language', () {
    expect(languageCode('eng'), 'en');
    expect(languageCode(' EN '), 'en');
    expect(languageCode('English'), 'en');
    expect(languageCode('fre'), 'fr');
    expect(languageCode('tlh'), 'tlh');
    expect(languageCode(null), '');
  });

  group('languageName', () {
    test('writes 2- and 3-letter codes in full', () {
      expect(languageName('en'), 'English');
      expect(languageName('eng'), 'English');
      expect(languageName('FRE'), 'French');
      expect(languageName('deu'), 'German');
      expect(languageName('ja'), 'Japanese');
    });

    test('keeps a code it does not know, and nothing for none', () {
      expect(languageName('tlh'), 'tlh');
      expect(languageName(null), isNull);
      expect(languageName('  '), isNull);
    });
  });

  group('subtitleMatchesLanguage', () {
    test('hides a subtitle clearly in another language', () {
      expect(subtitleMatchesLanguage('Flammen und Finsternis', 'eng'), isFalse);
      expect(subtitleMatchesLanguage('Flammen und Finsternis', null), isFalse);
      expect(subtitleMatchesLanguage('Le roman de la rose', 'en'), isFalse);
      expect(subtitleMatchesLanguage('Дети капитана Гранта', 'en'), isFalse);
    });

    test("shows one in the book's language", () {
      expect(subtitleMatchesLanguage('A Shatter Me Novel', 'eng'), isTrue);
      expect(subtitleMatchesLanguage('The Story of a Lifetime', null), isTrue);
      expect(subtitleMatchesLanguage('Flammen und Finsternis', 'ger'), isTrue);
      expect(subtitleMatchesLanguage('Дети капитана Гранта', 'ru'), isTrue);
    });

    test('shows one it cannot tell, including everyday English words', () {
      expect(subtitleMatchesLanguage('Off-Campus', 'en'), isTrue);
      expect(subtitleMatchesLanguage('Café Society', 'en'), isTrue);
      expect(subtitleMatchesLanguage('As Good As Gone', 'en'), isTrue);
      expect(subtitleMatchesLanguage('Die Trying', 'en'), isTrue);
    });
  });
}
