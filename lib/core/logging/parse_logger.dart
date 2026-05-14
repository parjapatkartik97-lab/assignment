import 'package:flutter/foundation.dart';

/// Lightweight structured logging for parser pipelines (debug-only noise).
class ParseLogger {
  ParseLogger({this.name = 'OcrParser'});

  final String name;

  void step(String step, String message, {Object? data}) {
    if (!kDebugMode) return;
    final suffix = data == null ? '' : ' | data=$data';
    // ignore: avoid_print
    print('[$name][$step] $message$suffix');
  }
}
