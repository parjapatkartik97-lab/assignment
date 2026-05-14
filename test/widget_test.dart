import 'package:flutter_test/flutter_test.dart';
import 'package:ocr_scanner_app/main.dart';

void main() {
  testWidgets('App renders home shell', (tester) async {
    await tester.pumpWidget(const OcrScannerApp());
    await tester.pumpAndSettle();
    expect(find.textContaining('On-device OCR'), findsOneWidget);
  });
}
