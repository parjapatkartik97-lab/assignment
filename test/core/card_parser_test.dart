import 'package:flutter_test/flutter_test.dart';
import 'package:ocr_scanner_app/core/parsers/card/card_parser.dart';

void main() {
  group('parseCard', () {
    test('parses spaced PAN + expiry + name with OCR noise', () {
      const raw = '''
        RUPAY
        4242 4242 4242 4242
        VALID THRU 12/29
        JOHN A DOE
      ''';
      final r = parseCard(raw);
      expect(r.validatedCardNumber, '4242424242424242');
      expect(r.maskedNumber.startsWith('XXXX'), isTrue);
      expect(r.expiryDisplay, '12/29');
      expect(r.holderName, contains('John'));
      expect(r.numberConfidence, greaterThan(0.9));
    });

    test('normalizes O/I confusions in digit-heavy context', () {
      const raw = '453201511283O366\n12/29\nJANE SMITH';
      final r = parseCard(raw);
      expect(r.validatedCardNumber, '4532015112830366');
    });

    test('invalid PAN yields no validated number', () {
      const raw = '4242 4242 4242 4241\n12/29\nJANE SMITH';
      final r = parseCard(raw);
      expect(r.validatedCardNumber, isNull);
      expect(r.maskedNumber, 'Not validated');
    });

    test('parses VALID THRU style expiry with OCR letter noise', () {
      const raw = '4283 0601 3456 7890\nVAL1D THRU 12 / 13\n';
      final r = parseCard(raw);
      expect(r.expiryDisplay, '12/13');
    });

    test('handles compact expiry MMyy', () {
      const raw = '4242424242424242 1229 JANE SMITH';
      final r = parseCard(raw);
      expect(r.expiryDisplay, '12/29');
    });

    test('extracts holder from NAME: line with trailing CRN / numbers', () {
      const raw = '''
4242424242424242
VALID THRU 12/29
NAME: AMIT VERMA CRN 99887766
''';
      final r = parseCard(raw);
      expect(r.holderName, contains('Amit'));
      expect(r.holderName, contains('Verma'));
    });

    test('extracts holder before CRN when honorific and noise share a line', () {
      const raw = '''
4242424242424242
MR RAVI KUMAR SHARMA CRN 123456
12/29
''';
      final r = parseCard(raw);
      expect(r.holderName, contains('Ravi'));
      expect(r.holderName, contains('Sharma'));
    });

    test('pulls embedded NAME from noisy single blob', () {
      const raw = 'VISA noise|NAME: SARAH LEE|more';
      final r = parseCard(raw);
      expect(r.holderName, contains('Sarah'));
    });
  });
}
