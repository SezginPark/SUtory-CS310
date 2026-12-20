import 'package:flutter_test/flutter_test.dart';
import 'package:sutory/models/post.dart';
import 'package:sutory/state/app_state.dart';
import 'package:sutory/utils/turkish_text.dart';
import 'package:sutory/utils/validators.dart';

import 'fakes/sample_data.dart';

void main() {
  group('TurkishText', () {
    test('lower and upper follow the Turkish rules for I and i', () {
      expect(TurkishText.lower('IŞIK'), 'ışık');
      expect(TurkishText.lower('İSTANBUL'), 'istanbul');
      expect(TurkishText.upper('istanbul'), 'İSTANBUL');
      expect(TurkishText.upper('ılık'), 'ILIK');
      expect(TurkishText.upper('şükrü'), 'ŞÜKRÜ');
    });

    test('fold ignores case and the marks of Turkish letters', () {
      expect(TurkishText.fold('Şükrü Çağlar'), 'sukru caglar');
      expect(TurkishText.fold('İSTANBUL'), 'istanbul');
      expect(TurkishText.fold('ILIK'), TurkishText.fold('ılık'));
      // Left over by Dart's own toLowerCase of "İ".
      expect(TurkishText.fold('i\u0307stanbul'), 'istanbul');
    });

    test('matches finds a word with or without Turkish letters', () {
      expect(TurkishText.matches('Şükrü Çağlar', 'sukru'), isTrue);
      expect(TurkishText.matches('Şükrü Çağlar', 'ÇAĞ'), isTrue);
      expect(TurkishText.matches('İstanbul', 'istanbul'), isTrue);
      expect(TurkishText.matches('istanbul', 'İSTANBUL'), isTrue);
      expect(TurkishText.matches('Ankara', 'izmir'), isFalse);
    });
  });

  group('validators', () {
    test('usernames can have Turkish letters', () {
      expect(Validators.username('şükrü_ı'), isNull);
      expect(Validators.username('ÇAĞLAR2026'), isNull);
      expect(Validators.username('ayşe gül'), isNotNull);
      expect(Validators.username('ali!'), isNotNull);
    });

    test('poll options that differ only in Turkish case are the same', () {
      expect(Validators.pollOption('IŞIK', <String>['ışık']), isNotNull);
      expect(Validators.pollOption('İyi', <String>['iyi']), isNotNull);
      expect(Validators.pollOption('şık', <String>['sık']), isNull);
    });
  });

  group('search', () {
    late AppState state;

    setUp(() => state = AppState(initialData: SampleData.data()));
    tearDown(() => state.dispose());

    test('posts are found without typing Turkish letters', () {
      final Post post = state.addPost(
        communityId: 'c_courses',
        title: 'İstanbul gezisi',
        content: 'Şükrü ile Çarşı’da buluşuyoruz',
      );

      expect(state.searchPosts('istanbul'), contains(post));
      expect(state.searchPosts('ISTANBUL'), contains(post));
      expect(state.searchPosts('sukru'), contains(post));
      expect(state.searchPosts('çarşı'), contains(post));
      expect(state.searchPosts('carsi'), contains(post));
    });

    test('community names are taken whatever the Turkish case', () async {
      await state.createCommunity(
        name: 'Müzik İşleri',
        description: 'Konserler ve prova saatleri',
      );
      expect(state.isCommunityNameTaken('MÜZİK İŞLERİ'), isTrue);
      expect(state.isCommunityNameTaken('müzik işleri'), isTrue);
      expect(state.searchCommunities('muzik').map((c) => c.name), <String>[
        'Müzik İşleri',
      ]);
    });
  });
}
