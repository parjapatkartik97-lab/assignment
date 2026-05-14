import 'dart:io';

import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';

/// Writes temporary PNGs tuned for **light/embossed**, **glossy**, or **busy-background**
/// card art. Caller must delete paths after use.
Future<List<String>> buildTemporaryEnhancedImagePaths(String inputPath) async {
  final out = <String>[];
  try {
    final bytes = await File(inputPath).readAsBytes();
    final decoded = img.decodeImage(bytes);
    if (decoded == null) return out;

    final dir = await getTemporaryDirectory();
    final stamp = DateTime.now().microsecondsSinceEpoch;

    var stage = decoded;
    final minSide = stage.width < stage.height ? stage.width : stage.height;
    // Upscale small captures so ML Kit sees thicker strokes (helps metallic emboss).
    if (minSide < 1100) {
      final scale = 1400 / minSide;
      final w = (stage.width * scale).round().clamp(800, 2400);
      final h = (stage.height * scale).round().clamp(600, 3200);
      stage = img.copyResize(stage, width: w, height: h, interpolation: img.Interpolation.linear);
    }

    Future<void> writePng(img.Image im, String tag) async {
      final path = '${dir.path}/ocr_enh_${tag}_$stamp.png';
      await File(path).writeAsBytes(img.encodePng(im, level: 4));
      out.add(path);
    }

    // Variant A: grayscale + strong contrast (reduces patterned background energy).
    var highContrast = img.grayscale(stage);
    highContrast = img.adjustColor(highContrast, contrast: 1.58, saturation: 0);
    await writePng(highContrast, 'hc');

    // Variant B: invert after mild contrast — often improves white-on-dark embossed digits.
    var inverted = img.grayscale(stage);
    inverted = img.adjustColor(inverted, contrast: 1.28, brightness: 1.03, saturation: 0);
    inverted = img.invert(inverted);
    await writePng(inverted, 'inv');

    // Variant C: gamma > 1 darkens bright pixels (pow(x,γ)); helps specular / foil emboss
    // when highlights are not fully clipped. (γ < 1 would brighten in this library.)
    var antiGlare = img.grayscale(stage);
    antiGlare = img.adjustColor(antiGlare, gamma: 1.42, contrast: 1.3, brightness: 0.96, saturation: 0);
    await writePng(antiGlare, 'gamma');

    // Variant D: mild contrast + sharpen — edges pop when specular blur smears strokes.
    var sharpened = img.grayscale(stage);
    sharpened = img.adjustColor(sharpened, contrast: 1.22, saturation: 0);
    sharpened = img.convolution(
      sharpened,
      filter: const [0, -1, 0, -1, 5, -1, 0, -1, 0],
    );
    await writePng(sharpened, 'sharp');
  } catch (_) {
    // Best-effort only; primary OCR still runs on the original file.
  }
  return out;
}
