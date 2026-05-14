import 'package:ocr_scanner_app/core/parsers/engine/extraction_strategy.dart';
import 'package:ocr_scanner_app/core/parsers/engine/text_extraction_context.dart';

final class ExpiryCandidate {
  const ExpiryCandidate({required this.display, required this.confidence});

  /// Always `MM/YY` when present.
  final String display;
  final double confidence;
}

final class ExpiryStrategy implements ExtractionStrategy<ExpiryCandidate?> {
  static final _delimited = RegExp(r'\b(0[1-9]|1[0-2])[/\s.\-]+(\d{2})\b');
  static final _compact = RegExp(r'(?<!\d)(0[1-9]|1[0-2])(\d{2})(?!\d)');
  /// Embossed cards often print `VALID THRU` in tiny type; OCR may garble letters.
  static final _validThru = RegExp(
    r'val(?:i|l|1){0,2}d\s*thr(?:u)?\s*:?\s*([01]?\d)\s*[\s/.\-]{1,5}\s*(\d{2})\b',
    caseSensitive: false,
  );

  @override
  ExpiryCandidate? extract(TextExtractionContext ctx) {
    final text = ctx.rawText;
    ExpiryCandidate? best;

    void consider(String mmRaw, String yy, double baseConf) {
      final mm = mmRaw.length == 1 ? '0$mmRaw' : mmRaw;
      final month = int.tryParse(mm);
      if (month == null || month < 1 || month > 12) return;
      final y = int.tryParse(yy);
      if (y == null) return;
      // Soft sanity: cards rarely show absurd centuries in OCR — still accept but adjust confidence.
      var conf = baseConf;
      if (y > 40 && y < 60) conf *= 0.85; // ambiguous century OCR
      final candidate = ExpiryCandidate(display: '$mm/$yy', confidence: conf);
      final prev = best;
      if (prev == null || candidate.confidence > prev.confidence) {
        best = candidate;
      }
    }

    for (final m in _validThru.allMatches(text)) {
      consider(m.group(1)!, m.group(2)!, 0.88);
    }
    for (final m in _delimited.allMatches(text)) {
      consider(m.group(1)!, m.group(2)!, 0.92);
    }
    for (final m in _compact.allMatches(text)) {
      consider(m.group(1)!, m.group(2)!, 0.78);
    }

    ctx.logger.step('expiry', best?.display ?? 'none');
    return best;
  }
}
