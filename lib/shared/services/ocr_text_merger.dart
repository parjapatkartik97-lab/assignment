/// Merges multiple OCR passes while deduping near-identical lines.
abstract final class OcrTextMerger {
  static String mergeUniqueLines(Iterable<String> segments) {
    final seen = <String>{};
    final buf = StringBuffer();
    for (final segment in segments) {
      for (final raw in segment.split('\n')) {
        final line = raw.replaceAll(RegExp(r'[ \t\u00a0]+'), ' ').trim();
        if (line.isEmpty) continue;
        final key = line.toUpperCase();
        if (!seen.add(key)) continue;
        if (buf.isNotEmpty) buf.writeln();
        buf.write(line);
      }
    }
    return buf.toString();
  }
}
