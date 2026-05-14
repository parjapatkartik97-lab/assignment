import 'package:ocr_scanner_app/core/utils/luhn.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('isValidCard', () {
    test('accepts common valid PAN lengths', () {
      expect(isValidCard('4242424242424242'), isTrue);
      expect(isValidCard('378282246310005'), isTrue); // Amex 15
    });

    test('rejects invalid checksum', () {
      expect(isValidCard('4242424242424243'), isFalse);
    });

    test('rejects too short / too long', () {
      expect(isValidCard('424242424242'), isFalse);
      final tooLong = List.filled(20, '4').join();
      expect(isValidCard(tooLong), isFalse);
    });

    test('rejects non-digit garbage after normalization boundary', () {
      expect(isValidCard('4242-4242-4242-4241'), isFalse);
    });
  });
}
