extension StringX on String {
  String get collapsedWhitespace => replaceAll(RegExp(r'\s+'), ' ').trim();

  bool get looksMostlyNumeric {
    if (isEmpty) return false;
    var digits = 0;
    for (final r in runes) {
      final c = String.fromCharCode(r);
      if (RegExp(r'\d').hasMatch(c)) digits++;
    }
    return digits / length > 0.55;
  }
}
