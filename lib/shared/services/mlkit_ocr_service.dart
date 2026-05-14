import 'dart:io' show File;

import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:ocr_scanner_app/shared/services/ocr_card_image_paths.dart';
import 'package:ocr_scanner_app/shared/services/ocr_service.dart';
import 'package:ocr_scanner_app/shared/services/ocr_text_merger.dart';

final class MlKitOcrService implements OcrService {
  MlKitOcrService({TextRecognizer? recognizer})
      : _recognizer = recognizer ?? TextRecognizer(script: TextRecognitionScript.latin);

  final TextRecognizer _recognizer;

  @override
  Future<String> recognizeText(String imagePath) async {
    final segments = <String>[];

    Future<void> runPath(String path) async {
      final input = InputImage.fromFilePath(path);
      final recognized = await _recognizer.processImage(input);
      if (recognized.text.trim().isNotEmpty) {
        segments.add(recognized.text);
      }
    }

    await runPath(imagePath);

    final extras = await buildTemporaryEnhancedImagePaths(imagePath);
    for (final path in extras) {
      try {
        await runPath(path);
      } catch (_) {
        // ignore per-variant failures
      } finally {
        try {
          await File(path).delete();
        } catch (_) {}
      }
    }

    if (segments.isEmpty) return '';
    if (segments.length == 1) return segments.first;
    return OcrTextMerger.mergeUniqueLines(segments);
  }

  @override
  Future<void> dispose() => _recognizer.close();
}
