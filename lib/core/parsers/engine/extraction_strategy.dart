import 'package:ocr_scanner_app/core/parsers/engine/text_extraction_context.dart';

abstract interface class ExtractionStrategy<T> {
  T extract(TextExtractionContext ctx);
}
