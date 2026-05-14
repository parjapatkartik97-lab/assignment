import 'dart:convert';

import 'package:ocr_scanner_app/core/extensions/string_extensions.dart';
import 'package:ocr_scanner_app/core/parsers/utils/digit_noise_mapper.dart';
import 'package:ocr_scanner_app/core/utils/luhn.dart';

/// Advanced ML Kit OCR post-processor: reconstructs card fields and returns **only** JSON.
abstract final class CardOcrPostProcessor {
  static const _banks = <(String, String)>[
    ('KOTAK MAHINDRA', 'Kotak Mahindra Bank'),
    ('KOTAK', 'Kotak Mahindra Bank'),
    ('HDFC BANK', 'HDFC Bank'),
    ('HDFC', 'HDFC Bank'),
    ('ICICI', 'ICICI Bank'),
    ('AXIS BANK', 'Axis Bank'),
    ('AXIS', 'Axis Bank'),
    ('STATE BANK OF INDIA', 'State Bank of India'),
    ('STATE BANK', 'State Bank of India'),
    ('SBI', 'State Bank of India'),
    ('YES BANK', 'Yes Bank'),
    ('YES', 'Yes Bank'),
    ('INDUSIND', 'IndusInd Bank'),
    ('PNB', 'Punjab National Bank'),
    ('UNION BANK', 'Union Bank of India'),
    ('BANK OF BARODA', 'Bank of Baroda'),
    ('BOB', 'Bank of Baroda'),
    ('IDFC', 'IDFC FIRST Bank'),
    ('FEDERAL BANK', 'Federal Bank'),
    ('RBL', 'RBL Bank'),
  ];

  static const _networks = <(String, String)>[
    ('MASTERCARD', 'MASTERCARD'),
    ('MASTER CARD', 'MASTERCARD'),
    ('MASTER', 'MASTERCARD'),
    ('VISA', 'VISA'),
    ('RUPAY', 'RUPAY'),
    ('AMERICAN EXPRESS', 'AMEX'),
    ('AMEX', 'AMEX'),
    ('DINERS', 'DINERS'),
  ];

  static final _expiryDelim = RegExp(r'\b(0[1-9]|1[0-2])\s*[/.\-]\s*(\d{2})\b');
  static final _expiryCompact = RegExp(r'(?<!\d)(0[1-9]|1[0-2])\d{2}(?!\d)');
  static final _validThru = RegExp(
    r'val(?:i|l|1){0,2}d\s*thr(?:u)?\s*:?\s*([01]?\d)\s*[\s/.\-]{1,5}\s*(\d{2})\b',
    caseSensitive: false,
  );

  /// Returns JSON object string with **only** the keys requested (empty strings when unknown).
  static String processToJson(String ocrText) {
    final upper = ocrText.toUpperCase();
    final normalized = _normalizeForScan(upper);

    final cardNumber = _extractCardNumber(ocrText);
    final expiry = _extractExpiry(normalized, upper);
    final holder = _extractHolderName(ocrText);
    final bank = _extractBank(upper);
    final network = _extractNetwork(upper);

    final map = <String, String>{
      'card_number': cardNumber ?? '',
      'card_holder_name': holder ?? '',
      'expiry_date': expiry ?? '',
      'bank_name': bank ?? '',
      'card_network': network ?? '',
    };
    return jsonEncode(map);
  }

  /// Human-readable map (same fields).
  static Map<String, String> processToMap(String ocrText) {
    final decoded = jsonDecode(processToJson(ocrText)) as Map<String, dynamic>;
    return decoded.map((k, v) => MapEntry(k, v?.toString() ?? ''));
  }

  static String _normalizeForScan(String upper) {
    var s = upper.replaceAll(RegExp(r'[^\w\s/.\-:;|]'), ' ');
    return s.collapsedWhitespace;
  }

  static String _mergeBrokenDigitGroups(String raw) {
    // Collapse separators *between* digits (keeps embossed spacing OCR artifacts).
    var s = raw.toUpperCase();
    s = s.replaceAll(RegExp(r'(?<=\d)[\s\-/.]{1,6}(?=\d)'), '');
    return s;
  }

  static String? _extractCardNumber(String original) {
    final candidates = <String>{};

    void collectFromChunk(String chunk) {
      for (final seg in chunk.split(RegExp(r'[^0-9OIlLsSBbZzGgQq|!]+'))) {
        if (seg.length < 13) continue;
        final digits = DigitNoiseMapper.normalizeDigitRun(seg);
        for (final m in RegExp(r'\d{13,19}').allMatches(digits)) {
          candidates.add(m.group(0)!);
        }
      }
    }

    // Line-by-line only so we never merge a PAN digit run with an expiry line (e.g. `...0357` + `12/13`).
    for (final raw in original.split(RegExp(r'[\n\r]+'))) {
      collectFromChunk(_mergeBrokenDigitGroups(raw).toUpperCase());
    }

    String? best;
    var bestScore = -1;
    for (final d in candidates) {
      if (d.length < 13 || d.length > 19) continue;
      var score = d.length == 16 ? 50 : (d.length == 15 ? 45 : 40);
      if (isValidCard(d)) score += 100;
      if (score > bestScore) {
        bestScore = score;
        best = d;
      }
    }
    return best;
  }

  static String? _extractExpiry(String normalizedSpace, String upper) {
    final text = '$normalizedSpace\n$upper';
    final hits = <_ExpiryHit>[];

    void add(String mmRaw, String yy, double score) {
      final mm = mmRaw.length == 1 ? '0$mmRaw' : mmRaw;
      final m = int.tryParse(mm);
      final y = int.tryParse(yy);
      if (m == null || y == null || m < 1 || m > 12) return;
      hits.add(_ExpiryHit('$mm/$yy', score));
    }

    for (final m in _validThru.allMatches(upper)) {
      add(m.group(1)!, m.group(2)!, 88);
    }
    for (final m in _expiryDelim.allMatches(text)) {
      add(m.group(1)!, m.group(2)!, 92);
    }
    for (final m in _expiryCompact.allMatches(text)) {
      final mm = m.group(1)!;
      final yy = m.group(0)!.substring(mm.length);
      add(mm, yy, 78);
    }

    if (hits.isEmpty) return null;

    int yyScore(String display) {
      final parts = display.split('/');
      if (parts.length != 2) return 0;
      final yy = int.tryParse(parts[1]) ?? 0;
      final nowYy = DateTime.now().year % 100;
      var s = 50 - (nowYy - yy).abs(); // prefer years near "now"
      if (yy >= 40 && yy <= 60) s -= 5; // ambiguous century
      return s;
    }

    hits.sort((a, b) {
      final byConf = b.score.compareTo(a.score);
      if (byConf != 0) return byConf;
      return yyScore(b.display).compareTo(yyScore(a.display));
    });
    return hits.first.display;
  }

  static bool _containsWord(String haystack, String word) {
    return RegExp(r'\b' + RegExp.escape(word) + r'\b', caseSensitive: false).hasMatch(haystack);
  }

  static String? _extractHolderName(String original) {
    final lines = original.split(RegExp(r'[\n\r|]+')).map((e) => e.trim()).where((e) => e.isNotEmpty).toList();

    String? scoreLine(String rawLine, int distanceFromBottom) {
      final rawLineUpper = rawLine.toUpperCase();
      if (RegExp(r'\d').hasMatch(rawLineUpper)) return null;
      final lettersOnly = rawLineUpper.replaceAll(RegExp(r'[^A-Z\s]'), ' ').collapsedWhitespace;
      if (!RegExp(r'^[A-Z]{1,20}(?:\s+[A-Z]{1,20}){1,5}$').hasMatch(lettersOnly)) return null;
      final tokens = lettersOnly.split(RegExp(r'\s+')).where((t) => t.isNotEmpty).toList();
      if (tokens.length < 2 || tokens.length > 4) return null;
      final longTokens = tokens.where((t) => t.length >= 2).length;
      if (longTokens < 2) return null;
      if (_banks.any((b) => _containsWord(rawLineUpper, b.$1))) return null;
      if (_networks.any((n) => _containsWord(rawLineUpper, n.$1))) return null;
      const noise = {'VALID', 'THRU', 'FROM', 'DEBIT', 'CREDIT', 'CARD', 'BANK', 'GOLD', 'PLATINUM', 'WORLD', 'CUSTOMER', 'HOLDER', 'NAME', 'NOME'};
      if (tokens.any((t) => noise.contains(t))) return null;

      var score = 60 + (tokens.length == 3 ? 8 : 0) + (distanceFromBottom * 3); // bottom bias
      if (lettersOnly.length > 28) score -= 10;
      return '${score.toStringAsFixed(0)}::$lettersOnly';
    }

    String? bestKey;
    for (var i = 0; i < lines.length; i++) {
      final dist = lines.length - 1 - i;
      final hit = scoreLine(lines[i], dist);
      if (hit == null) continue;
      if (bestKey == null || hit.compareTo(bestKey) > 0) bestKey = hit;
    }

    if (bestKey == null) return null;
    final name = bestKey.split('::').last;
    return _titleCaseWords(name);
  }

  static String? _extractBank(String upper) {
    for (final b in _banks) {
      if (_containsWord(upper, b.$1)) return b.$2;
    }
    return null;
  }

  static String? _extractNetwork(String upper) {
    for (final n in _networks) {
      if (_containsWord(upper, n.$1)) return n.$2;
    }
    return null;
  }

  static String _titleCaseWords(String upperName) {
    return upperName.split(RegExp(r'\s+')).map((w) {
      if (w.isEmpty) return w;
      final lower = w.toLowerCase();
      return lower[0].toUpperCase() + lower.substring(1).toLowerCase();
    }).join(' ');
  }
}

final class _ExpiryHit {
  _ExpiryHit(this.display, this.score);
  final String display;
  final double score;
}
