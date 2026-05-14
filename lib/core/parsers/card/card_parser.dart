import 'package:ocr_scanner_app/core/logging/parse_logger.dart';
import 'package:ocr_scanner_app/core/models/card_details.dart';
import 'package:ocr_scanner_app/core/parsers/card/strategies/card_number_strategy.dart';
import 'package:ocr_scanner_app/core/parsers/card/strategies/expiry_strategy.dart';
import 'package:ocr_scanner_app/core/parsers/card/strategies/holder_name_strategy.dart';
import 'package:ocr_scanner_app/core/parsers/engine/text_extraction_context.dart';
import 'package:ocr_scanner_app/core/parsers/ocr_cleanup_pipeline.dart';
import 'package:ocr_scanner_app/core/utils/luhn.dart';

/// Public API: `CardDetails parseCard(String rawText)`.
typedef CardParserApi = CardDetails Function(String rawText);

final class CardParser {
  CardParser({
    OcrCleanupPipeline? cleanup,
    ParseLogger? logger,
    CardNumberStrategy? numberStrategy,
    ExpiryStrategy? expiryStrategy,
    HolderNameStrategy? nameStrategy,
  })  : _cleanup = cleanup ?? OcrCleanupPipeline(logger: logger),
        _logger = logger ?? ParseLogger(name: 'CardParser'),
        _numberStrategy = numberStrategy ?? CardNumberStrategy(),
        _expiryStrategy = expiryStrategy ?? ExpiryStrategy(),
        _nameStrategy = nameStrategy ?? HolderNameStrategy();

  final OcrCleanupPipeline _cleanup;
  final ParseLogger _logger;
  final CardNumberStrategy _numberStrategy;
  final ExpiryStrategy _expiryStrategy;
  final HolderNameStrategy _nameStrategy;

  CardDetails parseCard(String rawText) {
    final cleaned = _cleanup.run(rawText);
    final lines = _cleanup.lines(cleaned);
    final ctx = TextExtractionContext(rawText: cleaned, lines: lines, logger: _logger);

    final number = _numberStrategy.extract(ctx);
    final expiry = _expiryStrategy.extract(ctx);
    final holder = _nameStrategy.extract(ctx);

    final validated = (number != null && isValidCard(number.digits)) ? number.digits : null;
    final masked = validated == null ? 'Not validated' : maskCardNumber(validated);

    final numberConf = number?.confidence ?? 0.0;
    if (validated != null) {
      // Boost confidence when checksum passes.
      _logger.step('luhn', 'pass len=${validated.length}');
    } else {
      _logger.step('luhn', 'fail or missing');
    }

    final expiryConf = expiry?.confidence ?? 0.0;
    final nameConf = holder?.confidence ?? 0.0;

    final overall = [validated == null ? 0.0 : numberConf, expiryConf, nameConf].reduce((a, b) => a < b ? a : b);

    return CardDetails(
      validatedCardNumber: validated,
      maskedNumber: masked,
      expiryDisplay: expiry?.display,
      holderName: holder?.name,
      numberConfidence: validated == null ? 0.0 : numberConf,
      expiryConfidence: expiryConf,
      nameConfidence: nameConf,
      overallConfidence: overall,
    );
  }
}

/// Top-level function required by the assignment spec.
CardDetails parseCard(String rawText) => CardParser().parseCard(rawText);
