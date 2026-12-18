import 'package:flutter_test/flutter_test.dart';
import 'package:sutory/utils/content_filter.dart';
import 'package:sutory/utils/validators.dart';

void main() {
  group('content filter', () {
    test('normal posts and comments pass', () {
      for (final String text in <String>[
        'Anyone selling a used calculator?',
        'Sıkıntı yok, yarın görüşürüz',
        'Picnic at the lake on Sunday',
        'Analysis of Algorithms final is on Monday',
        'I read a Dickens novel for class',
        'CS310 Step 2 questions',
      ]) {
        expect(ContentFilter.isInappropriate(text), isFalse, reason: text);
      }
    });

    test('English and Turkish swear words are caught', () {
      expect(ContentFilter.blockedWordIn('What the fuck'), 'fuck');
      expect(ContentFilter.blockedWordIn('such a motherfucker'), 'fuck');
      expect(ContentFilter.blockedWordIn('This is SHIT.'), 'shit');
      expect(ContentFilter.blockedWordIn('siktir git'), 'siktir');
      expect(ContentFilter.blockedWordIn('amk ya'), 'amk');
    });

    test('Turkish letters and look-alike symbols do not hide a word', () {
      expect(ContentFilter.blockedWordIn('Ş1KT1R'), 'siktir');
      expect(ContentFilter.blockedWordIn('sh1t happens'), 'shit');
      expect(ContentFilter.blockedWordIn('şerefsiz'), 'serefsiz');
      expect(ContentFilter.blockedWordIn(r'b1tch'), 'bitch');
    });
  });

  group('validators use the filter', () {
    test('post title, content and poll options', () {
      expect(Validators.postTitle('Clean title'), isNull);
      expect(Validators.postTitle('This is shit'), ContentFilter.message);
      expect(
        Validators.postContent('What the fuck is this exam'),
        ContentFilter.message,
      );
      expect(
        Validators.pollOption('siktir', <String>['Yes']),
        ContentFilter.message,
      );
    });

    test('comments', () {
      expect(Validators.cleanText('Great post, thanks!'), isNull);
      expect(Validators.cleanText('amk'), ContentFilter.message);
      expect(Validators.cleanText(null), isNull);
    });
  });
}
