import 'package:ocr_scanner_app/core/extensions/string_extensions.dart';
import 'package:ocr_scanner_app/core/logging/parse_logger.dart';

/// Deterministic OCR text cleanup before strategy-specific parsing.
final class OcrCleanupPipeline {
  OcrCleanupPipeline({ParseLogger? logger}) : _logger = logger ?? ParseLogger(name: 'OcrCleanup');

  final ParseLogger _logger;

  String run(String raw) {
    var text = raw.replaceAll('\r', '\n');
    text = text.replaceAll(RegExp(r'[|]{2,}'), '|');
    text = text.replaceAll(RegExp(r'[_]{2,}'), ' ');
    text = text.replaceAll(RegExp(r'[~`]+'), ' ');
    // Preserve line breaks; only collapse horizontal whitespace within a line.
    text = text
        .split('\n')
        .map((line) => line.replaceAll(RegExp(r'[ \t]+'), ' ').trim())
        .where((line) => line.isNotEmpty)
        .join('\n');
    _logger.step('cleanup', 'normalized length=${text.length}');
    return text;
  }

  List<String> lines(String cleaned) {
    final parts = cleaned.split('\n').map((e) => e.collapsedWhitespace).where((e) => e.isNotEmpty).toList();
    _logger.step('lines', 'count=${parts.length}');
    return parts;
  }
}
