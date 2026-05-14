import 'package:ocr_scanner_app/core/logging/parse_logger.dart';

/// Shared parsing context (lines + raw) for modular strategies.
final class TextExtractionContext {
  TextExtractionContext({
    required this.rawText,
    required this.lines,
    required this.logger,
  });

  final String rawText;
  final List<String> lines;
  final ParseLogger logger;
}
