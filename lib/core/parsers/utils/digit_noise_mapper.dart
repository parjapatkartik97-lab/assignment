import 'package:ocr_scanner_app/core/extensions/string_extensions.dart';

/// OCR digit confusions applied only in digit-heavy contexts.
abstract final class DigitNoiseMapper {
  static const Map<String, String> _map = {
    'O': '0',
    'o': '0',
    'Q': '0',
    'D': '0', // sometimes in fonts
    'I': '1',
    'l': '1',
    '|': '1',
    'L': '1',
    '!': '1',
    'S': '5',
    's': '5',
    'B': '8',
    'b': '8',
    'Z': '2',
    'z': '2',
    'G': '6',
    'g': '6',
  };

  static String? mapChar(String c) => _map[c];

  static String normalizeDigitRun(String chunk) {
    final sb = StringBuffer();
    for (final r in chunk.runes) {
      final ch = String.fromCharCode(r);
      if (RegExp(r'\d').hasMatch(ch)) {
        sb.write(ch);
      } else {
        final m = _map[ch];
        if (m != null) sb.write(m);
      }
    }
    return sb.toString();
  }

  static double _letterRatio(String line) {
    if (line.isEmpty) return 0;
    var letters = 0;
    for (final r in line.runes) {
      final ch = String.fromCharCode(r);
      if (RegExp(r'[A-Za-z]').hasMatch(ch)) letters++;
    }
    return letters / line.length;
  }

  static final _proseDigitLineHints = RegExp(
    r'\b(NO|AC|A/C|IFSC|MICR|BRANCH|NAME|PHONE|EMAIL|CIF|ACCOUNT)\b',
    caseSensitive: false,
  );

  static String digitizeLine(String line) {
    // Banking keywords often appear on mixed alphanumeric lines; never apply homoglyphs there.
    if (_proseDigitLineHints.hasMatch(line)) {
      return line.replaceAll(RegExp(r'\D'), '');
    }

    final lr = _letterRatio(line);
    // Prose-heavy lines: keep digits as-is without mapping letters like `O` in "NO".
    if (lr >= 0.30 && !line.looksMostlyNumeric) {
      return line.replaceAll(RegExp(r'\D'), '');
    }

    final sb = StringBuffer();
    for (final r in line.runes) {
      final ch = String.fromCharCode(r);
      if (RegExp(r'\d').hasMatch(ch)) {
        sb.write(ch);
      } else {
        final m = _map[ch];
        if (m != null) {
          sb.write(m);
        }
      }
    }
    return sb.toString();
  }
}
