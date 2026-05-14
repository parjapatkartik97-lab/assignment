import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:ocr_scanner_app/core/parsers/card/card_ocr_post_processor.dart';

void main() {
  test('JSON contains only required keys and empty strings', () {
    final j = CardOcrPostProcessor.processToJson('garbage');
    final m = jsonDecode(j) as Map<String, dynamic>;
    expect(m.keys.toSet(), {'card_number', 'card_holder_name', 'expiry_date', 'bank_name', 'card_network'});
    expect(m['card_number'], '');
  });

  test('merges spaced PAN, HDFC bank, Rupay network, expiry and name', () {
    const ocr = '''
HDFC BANK
4242 4242 4242 4242
VALID THRU 12/29
JANE Q PUBLIC
RUPAY
''';
    final m = jsonDecode(CardOcrPostProcessor.processToJson(ocr)) as Map<String, dynamic>;
    expect(m['card_number'], '4242424242424242');
    expect(m['expiry_date'], '12/29');
    expect(m['card_holder_name'], contains('Jane'));
    expect(m['bank_name'], contains('HDFC'));
    expect(m['card_network'], 'RUPAY');
  });

  test('Kotak-style broken spacing still yields digits', () {
    const ocr = 'KOTAK\n4283 0605 44 00 0357\n12/13\nVISA\n';
    final m = jsonDecode(CardOcrPostProcessor.processToJson(ocr)) as Map<String, dynamic>;
    expect(m['card_number'], '4283060544000357');
    expect(m['expiry_date'], '12/13');
    expect(m['bank_name'], contains('Kotak'));
    expect(m['card_network'], 'VISA');
  });
}
