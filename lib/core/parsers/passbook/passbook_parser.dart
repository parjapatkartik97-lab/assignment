import 'package:ocr_scanner_app/core/extensions/string_extensions.dart';
import 'package:ocr_scanner_app/core/logging/parse_logger.dart';
import 'package:ocr_scanner_app/core/models/bank_details.dart';
import 'package:ocr_scanner_app/core/parsers/ocr_cleanup_pipeline.dart';
import 'package:ocr_scanner_app/core/parsers/utils/digit_noise_mapper.dart';

final class PassbookParser {
  PassbookParser({OcrCleanupPipeline? cleanup, ParseLogger? logger})
      : _cleanup = cleanup ?? OcrCleanupPipeline(logger: logger),
        _logger = logger ?? ParseLogger(name: 'PassbookParser');

  final OcrCleanupPipeline _cleanup;
  final ParseLogger _logger;

  static final _ifsc = RegExp(r'\b([A-Z]{4})0([A-Z0-9]{6})\b');
  static final _ifscNoise = RegExp(r'\b([A-Za-z]{4})[oO0]([A-Za-z0-9]{6})\b');
  static final _digitRun = RegExp(r'\d{6,18}');

  BankDetails parsePassbook(String rawText) {
    final cleaned = _cleanup.run(rawText);
    final lines = _cleanup.lines(cleaned);
    final upperFull = cleaned.toUpperCase();

    final ifsc = _extractIfsc(upperFull, lines);
    final account = _extractAccount(lines, ifsc?.value);
    final name = _extractName(lines, ifsc?.value, account?.value);

    final nameConf = name?.confidence ?? 0.0;
    final accConf = account?.confidence ?? 0.0;
    final ifscConf = ifsc?.confidence ?? 0.0;
    final overall = [nameConf, accConf, ifscConf].reduce((a, b) => a < b ? a : b);

    return BankDetails(
      accountHolderName: name?.value,
      accountNumber: account?.value,
      ifscCode: ifsc?.value,
      nameConfidence: nameConf,
      accountConfidence: accConf,
      ifscConfidence: ifscConf,
      overallConfidence: overall,
    );
  }

  _ScoredString? _extractIfsc(String upperFull, List<String> lines) {
    final seen = <String>{};
    _ScoredString? best;

    void consider(String raw, double conf) {
      final normalized = _normalizeIfsc(raw.toUpperCase());
      if (!seen.add(normalized)) return;
      final candidate = _ScoredString(normalized, conf);
      final prev = best;
      if (prev == null || candidate.confidence > prev.confidence) {
        best = candidate;
      }
    }

    for (final m in _ifsc.allMatches(upperFull)) {
      consider('${m.group(1)}0${m.group(2)}', 0.95);
    }

    for (final line in lines) {
      final u = line.toUpperCase();
      for (final m in _ifscNoise.allMatches(u)) {
        final a = m.group(1)!.toUpperCase();
        final b = m.group(2)!.toUpperCase().replaceAll('O', '0');
        consider('${a}0$b', 0.82);
      }
    }

    _logger.step('ifsc', best?.value ?? 'none');
    return best;
  }

  static String _normalizeIfsc(String code) {
    if (code.length != 11) return code;
    final head = code.substring(0, 5);
    final tail = code.substring(5).replaceAll('O', '0');
    return '$head$tail';
  }

  _ScoredString? _extractAccount(List<String> lines, String? ifscCode) {
    final candidates = <String, double>{};

    double scoreFor(String digits, {required String contextLine}) {
      var score = 40.0 + digits.length.toDouble();
      final upperCtx = contextLine.toUpperCase();

      const boosts = ['A/C', 'AC NO', 'ACCOUNT', 'ACC', 'A . C', 'CIF'];
      if (boosts.any(upperCtx.contains)) score += 35;

      // Penalize leading-zero account candidates unless strongly supported (OCR often prefixes noise).
      if (digits.startsWith('0') && digits.length >= 11) {
        score -= 30;
      }

      // Penalize obvious phone patterns (India).
      if (digits.length == 10) {
        final first = digits.codeUnitAt(0) - 48;
        if (first == 6 || first == 7 || first == 8 || first == 9) score -= 80;
      }

      // Penalize date-like runs.
      if (RegExp(r'(19|20)\d{6}$').hasMatch(digits)) score -= 25;
      if (RegExp(r'^\d{8}$').hasMatch(digits)) {
        final dd = int.tryParse(digits.substring(0, 2));
        final mm = int.tryParse(digits.substring(2, 4));
        if (dd != null && mm != null && dd >= 1 && dd <= 31 && mm >= 1 && mm <= 12) {
          score -= 40;
        }
      }

      // Penalize if identical to a substring of IFSC tail (rare but noisy).
      if (ifscCode != null && ifscCode.replaceAll(RegExp(r'\D'), '').contains(digits)) score -= 10;

      // Prefer typical Indian account lengths.
      if (digits.length >= 12 && digits.length <= 16) score += 10;

      return score;
    }

    for (final line in lines) {
      final digitized = DigitNoiseMapper.digitizeLine(line);
      for (final m in _digitRun.allMatches(digitized)) {
        final d = m.group(0)!;
        if (d.length < 9) continue;
        final s = scoreFor(d, contextLine: line);
        candidates.update(d, (prev) => prev > s ? prev : s, ifAbsent: () => s);
      }
    }

    // Additional sweep with explicit line separators to avoid merging unrelated digit runs.
    final stitched = lines.map(DigitNoiseMapper.digitizeLine).join('|');
    for (final m in _digitRun.allMatches(stitched)) {
      final d = m.group(0)!;
      if (d.length < 9) continue;
      final s = scoreFor(d, contextLine: lines.join('\n'));
      candidates.update(d, (prev) => prev > s ? prev : s, ifAbsent: () => s);
    }

    if (candidates.isEmpty) {
      _logger.step('account', 'none');
      return null;
    }

    final bestEntry = candidates.entries.reduce((a, b) => a.value >= b.value ? a : b);
    final conf = (bestEntry.value / 120.0).clamp(0.0, 0.95);
    _logger.step('account', 'picked=${bestEntry.key} score=${bestEntry.value.toStringAsFixed(1)}');
    return _ScoredString(bestEntry.key, conf);
  }

  _ScoredString? _extractName(List<String> lines, String? ifsc, String? accountDigits) {
    _ScoredString? best;

    const blocked = <String>{
      'IFSC',
      'MICR',
      'BRANCH',
      'PASSBOOK',
      'BANK',
      'ACCOUNT',
      'A/C',
      'NO.',
      'NO ',
      'CODE',
      'STATE',
      'INDIA',
      'RUPEES',
      'DATE',
      'TRANSACTION',
    };

    for (var i = 0; i < lines.length; i++) {
      final line = lines[i].collapsedWhitespace;
      if (line.looksMostlyNumeric) continue;
      final upper = line.toUpperCase();
      if (blocked.any(upper.contains)) continue;
      if (ifsc != null && upper.contains(ifsc)) continue;
      if (accountDigits != null && line.replaceAll(RegExp(r'\D'), '').contains(accountDigits)) continue;

      final tokens = line.split(RegExp(r'\s+')).where((t) => t.isNotEmpty).toList();
      if (tokens.length < 2 && line.length < 8) continue;

      var letters = 0;
      var total = 0;
      for (final t in tokens) {
        total += t.length;
        letters += RegExp(r'[A-Za-z]').allMatches(t).length;
      }
      if (total == 0) continue;
      final letterRatio = letters / total;
      if (letterRatio < 0.55) continue;

      var score = 35.0 * letterRatio + (tokens.length >= 2 ? 10.0 : 0.0);
      // Position prior: early lines often contain bank branding; mid lines often names.
      if (i <= 2) score += 6;
      if (i >= 3 && i <= 10) score += 10;
      if (line.length > 42) score -= 8;

      final conf = (score / 80.0).clamp(0.0, 0.92);
      final candidate = _ScoredString(_titleCase(line), conf);
      final prev = best;
      if (prev == null || candidate.confidence > prev.confidence) {
        best = candidate;
      }
    }

    _logger.step('name', best?.value ?? 'none');
    return best;
  }

  static String _titleCase(String input) {
    return input.split(RegExp(r'\s+')).map((w) {
      if (w.isEmpty) return w;
      final lower = w.toLowerCase();
      return lower[0].toUpperCase() + lower.substring(1);
    }).join(' ');
  }
}

final class _ScoredString {
  _ScoredString(this.value, this.confidence);
  final String value;
  final double confidence;
}

BankDetails parsePassbook(String rawText) => PassbookParser().parsePassbook(rawText);
