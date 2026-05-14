import 'package:flutter_test/flutter_test.dart';
import 'package:ocr_scanner_app/core/parsers/passbook/passbook_parser.dart';

void main() {
  group('parsePassbook', () {
    test('extracts IFSC + prefers account line near label', () {
      const raw = '''
STATE BANK OF INDIA
A/C NO 30123456789
IFSC SBIN0001234
9876543210
MR RAVI KUMAR SHARMA
''';
      final r = parsePassbook(raw);
      expect(r.ifscCode, 'SBIN0001234');
      expect(r.accountNumber, '30123456789');
      expect(r.accountHolderName, isNotNull);
      expect(r.accountHolderName!.toLowerCase(), contains('ravi'));
    });

    test('down-ranks 10 digit mobile-like numbers', () {
      const raw = '''
ACCOUNT 30123456789012
PHONE 9876543210
IFSC HDFC0001234
ANITA PATEL
''';
      final r = parsePassbook(raw);
      expect(r.ifscCode, 'HDFC0001234');
      expect(r.accountNumber, isNot(equals('9876543210')));
      expect(r.accountNumber, '30123456789012');
    });

    test('handles noisy IFSC zero read as letter O', () {
      const raw = 'Branch IFSC: SBIN0O01234\nACCOUNT 1234567890123456\nNAME: AMIT VERMA';
      final r = parsePassbook(raw);
      expect(r.ifscCode, 'SBIN0001234');
      expect(r.accountNumber, isNotNull);
    });

    test('tolerates missing fields without throwing', () {
      final r = parsePassbook('random noisy text 123');
      expect(r.accountHolderName, anyOf(isNull, isNotEmpty));
    });
  });
}
