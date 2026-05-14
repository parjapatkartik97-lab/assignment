import 'package:ocr_scanner_app/core/extensions/string_extensions.dart';
import 'package:ocr_scanner_app/core/parsers/engine/extraction_strategy.dart';
import 'package:ocr_scanner_app/core/parsers/engine/text_extraction_context.dart';
import 'package:ocr_scanner_app/core/parsers/utils/digit_noise_mapper.dart';
import 'package:ocr_scanner_app/core/utils/luhn.dart';

final class CardNumberCandidate {
  const CardNumberCandidate({required this.digits, required this.confidence});

  final String digits;
  final double confidence;
}

final class CardNumberStrategy implements ExtractionStrategy<CardNumberCandidate?> {
  @override
  CardNumberCandidate? extract(TextExtractionContext ctx) {
    final candidates = <String>{};
    void collectFrom(String s) {
      final re = RegExp(r'\d{13,19}');
      for (final m in re.allMatches(s)) {
        candidates.add(m.group(0)!);
      }
    }

    for (final line in ctx.lines) {
      collectFrom(DigitNoiseMapper.digitizeLine(line));
    }

    // Token-wise raw sweep prevents merging unrelated digit spans (e.g. PAN + expiry).
    final rawSweep = StringBuffer();
    for (final token in ctx.rawText.split(RegExp(r'\s+'))) {
      if (token.isEmpty) continue;
      final digitChars = RegExp(r'\d').allMatches(token).length;
      if (digitChars == 0) continue;
      if (token.looksMostlyNumeric || digitChars >= 10) {
        rawSweep.write(DigitNoiseMapper.digitizeLine(token));
        rawSweep.write('|');
      }
    }
    collectFrom(rawSweep.toString());

    ctx.logger.step('card_number', 'candidates=${candidates.length}');

    CardNumberCandidate? best;
    for (final digits in candidates) {
      final valid = isValidCard(digits);
      var conf = 0.0;
      if (valid) {
        conf = digits.length == 16 ? 0.98 : (digits.length == 15 ? 0.9 : 0.82);
      } else {
        // Weak signal for UX/debug only — invalid numbers are discarded for validation.
        conf = (digits.length.clamp(13, 19) / 19.0) * 0.18;
      }
      final candidate = CardNumberCandidate(digits: digits, confidence: conf);
      final prev = best;
      if (prev == null) {
        best = candidate;
        continue;
      }
      final bestValid = isValidCard(prev.digits);
      if (valid && !bestValid) {
        best = candidate;
        continue;
      }
      if (valid == bestValid) {
        if (candidate.confidence > prev.confidence) {
          best = candidate;
        } else if ((candidate.confidence - prev.confidence).abs() < 1e-6 && digits.length > prev.digits.length) {
          best = candidate;
        }
      }
    }

    return best;
  }
}
