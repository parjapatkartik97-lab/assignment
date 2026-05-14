import 'package:ocr_scanner_app/core/extensions/string_extensions.dart';
import 'package:ocr_scanner_app/core/parsers/engine/extraction_strategy.dart';
import 'package:ocr_scanner_app/core/parsers/engine/text_extraction_context.dart';

final class HolderNameCandidate {
  const HolderNameCandidate({required this.name, required this.confidence});
  final String name;
  final double confidence;
}

final class HolderNameStrategy implements ExtractionStrategy<HolderNameCandidate?> {
  /// Whole-line rejection (marketing / network / validity boilerplate).
  static const _blockedLine = <String>{
    'VALID',
    'THRU',
    'FROM',
    'BANK',
    'VISA',
    'MAST',
    'AMEX',
    'RUPAY',
    'WORLD',
    'GOLD',
    'PLATINUM',
    'DEBIT',
    'CREDIT',
    'WWW',
    'HTTP',
    'NFC',
    'CONTACTLESS',
    'KOTAK',
    'HDFC',
    'ICICI',
    'SBI',
    'AXIS',
    'PAYSHOP',
  };

  /// Stop collecting name tokens when these appear (often appended on same OCR line).
  static const _stopTokens = <String>{
    'CRN',
    'CIF',
    'IFSC',
    'MICR',
    'VALID',
    'VISA',
    'DEBIT',
    'CREDIT',
    'RUPAY',
    'MASTERCARD',
    'MAST',
    'AMEX',
    'PLATINUM',
    'GOLD',
    'WORLD',
    'COPY',
    'SAMPLE',
    'SPECIMEN',
    'NOT',
    'TRANSFERABLE',
    'EXTRA',
    'TEXT',
    'QR',
    'NFC',
  };

  /// Embedded "NAME: ..." across noisy OCR (single line or glued text).
  static final _embeddedLabel = RegExp(
    r'(?:^|[\n\r|])(?:NAME|NOME|CARD\s*HOLDER|HOLDER|CUSTOMER|ACC(?:OUNT)?\s*HOLDER)\b\s*:?\s*([^\n\r|]{2,60})',
    caseSensitive: false,
    multiLine: true,
  );

  static final _leadingLabel = RegExp(
    r'^(?:NAME|NOME|CARD\s*HOLDER|HOLDER|CUSTOMER|ACC(?:OUNT)?\s*HOLDER)\b\s*:?\s*',
    caseSensitive: false,
  );

  static final _honorific = RegExp(
    r'^(?:MR|MRS|MS|MISS|DR|SHRI|SMT|SRI|PT)\.?\s+',
    caseSensitive: false,
  );

  static final _trailingNoise = RegExp(
    r'(?:\s+(?:CRN|CIF|IFSC)\b.*|\s+\d[\d\sOIl|]{4,}|\s+[|/@]{1,4}\s*.*)$',
    caseSensitive: false,
  );

  @override
  HolderNameCandidate? extract(TextExtractionContext ctx) {
    HolderNameCandidate? best;

    void consider(String? rawName, double baseConf) {
      final cleaned = _normalizeCandidateName(rawName);
      if (cleaned == null) return;
      final conf = _scoreName(cleaned, baseConf);
      final candidate = HolderNameCandidate(name: _titleCase(cleaned), confidence: conf);
      final prev = best;
      if (prev == null || candidate.confidence > prev.confidence) {
        best = candidate;
      }
    }

    // 1) Explicit label patterns anywhere in OCR blob.
    for (final m in _embeddedLabel.allMatches(ctx.rawText)) {
      final slice = m.group(1);
      if (slice == null) continue;
      consider(_stripTrailingJunk(slice), 0.86);
    }

    // 2) Line-wise heuristics with prefix/suffix cleanup.
    for (final rawLine in ctx.lines) {
      var line = rawLine.collapsedWhitespace;
      if (line.isEmpty) continue;
      if (line.contains('#')) continue;
      if (_lineHasExpiryLike(line)) continue;

      final upper = line.toUpperCase();
      if (_blockedLine.any(upper.contains)) continue;

      if (line.length > 96) {
        line = line.substring(0, 96).trim();
      }

      final stripped = _stripLeadingLabels(line);
      final trimmed = _stripTrailingJunk(stripped);
      final span = _extractNameTokenRun(trimmed);
      if (span != null && span.length >= 3) {
        consider(span, 0.72);
      }
      // Fallback: whole cleaned line if it still looks name-like.
      final whole = _stripTrailingJunk(_stripLeadingLabels(line));
      consider(whole, 0.58);
    }

    ctx.logger.step('holder_name', best?.name ?? 'none');
    return best;
  }

  static String _stripLeadingLabels(String line) {
    var s = line.trim();
    s = s.replaceFirst(_leadingLabel, '');
    s = s.replaceFirst(_honorific, '');
    return s.trim();
  }

  static String _stripTrailingJunk(String line) {
    var s = line.trim();
    s = s.replaceFirst(_trailingNoise, '');
    s = s.replaceAll(RegExp(r'\s{2,}'), ' ').trim();
    return s;
  }

  /// Pulls the longest initial run of human-name-like tokens; stops at noise / digits-heavy tokens.
  static String? _extractNameTokenRun(String line) {
    final tokens = line.split(RegExp(r'\s+')).where((t) => t.isNotEmpty).toList();
    if (tokens.isEmpty) return null;

    final buf = <String>[];
    for (final t in tokens) {
      final u = _stripEdgePunctuation(t);
      if (u.isEmpty) continue;
      final key = u.toUpperCase();
      if (_stopTokens.contains(key)) break;
      if (_looksDigitHeavy(u)) break;
      if (!_looksLikeNameToken(u)) {
        if (buf.isEmpty) continue;
        break;
      }
      buf.add(u);
      if (buf.length >= 6) break;
    }
    if (buf.length < 2) return null;
    return buf.join(' ');
  }

  static String _stripEdgePunctuation(String t) {
    var s = t.trim();
    while (s.isNotEmpty) {
      final first = s[0];
      if (RegExp(r'[A-Za-z]').hasMatch(first)) break;
      s = s.substring(1);
    }
    while (s.isNotEmpty) {
      final last = s[s.length - 1];
      if (RegExp(r'[A-Za-z0-9]').hasMatch(last)) break;
      s = s.substring(0, s.length - 1);
    }
    return s;
  }

  static bool _looksDigitHeavy(String t) {
    var digits = 0;
    for (final r in t.runes) {
      final c = String.fromCharCode(r);
      if (RegExp(r'\d').hasMatch(c)) digits++;
    }
    return digits >= 2 || (digits == 1 && t.length <= 3);
  }

  static bool _looksLikeNameToken(String t) {
    if (t.length > 22) return false;
    return RegExp(r"^[A-Za-z][A-Za-z.'-]{0,20}$").hasMatch(t);
  }

  static String? _normalizeCandidateName(String? raw) {
    if (raw == null) return null;
    var s = raw.collapsedWhitespace;
    s = _stripLeadingLabels(s);
    s = _stripTrailingJunk(s);
    s = s.replaceAll(RegExp(r'\s{2,}'), ' ').trim();
    if (s.length < 3) return null;
    if (s.length > 48) s = s.substring(0, 48).trim();
    final upper = s.toUpperCase();
    if (_blockedLine.any(upper.contains)) return null;
    final tokens = s.split(RegExp(r'\s+')).where((t) => t.isNotEmpty).toList();
    if (tokens.length < 2) return null;
    return s;
  }

  static double _scoreName(String cleaned, double base) {
    var letters = 0;
    var total = 0;
    for (final ch in cleaned.runes) {
      final c = String.fromCharCode(ch);
      total++;
      if (RegExp(r'[A-Za-z]').hasMatch(c)) letters++;
    }
    if (total == 0) return base;
    final letterRatio = letters / total;
    var conf = base + 0.25 * letterRatio;
    final tokenCount = cleaned.split(RegExp(r'\s+')).length;
    if (tokenCount >= 3) conf += 0.05;
    return conf.clamp(0.0, 0.95);
  }

  /// Avoids skipping name lines when long CRNs contain digit pairs like `12`+`34`
  /// (the previous loose pattern treated that as an expiry).
  static bool _lineHasExpiryLike(String line) {
    if (RegExp(r'\b(0[1-9]|1[0-2])\s*[/.\-]\s*\d{2}\b').hasMatch(line)) return true;
    if (RegExp(r'(?<!\d)(0[1-9]|1[0-2])\d{2}(?!\d)').hasMatch(line)) return true;
    return false;
  }

  static String _titleCase(String input) {
    return input.split(RegExp(r'\s+')).map((w) {
      if (w.isEmpty) return w;
      final lower = w.toLowerCase();
      return lower[0].toUpperCase() + lower.substring(1);
    }).join(' ');
  }
}
