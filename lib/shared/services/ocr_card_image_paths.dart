import 'ocr_card_image_paths_io.dart' if (dart.library.html) 'ocr_card_image_paths_stub.dart' as impl;

Future<List<String>> buildTemporaryEnhancedImagePaths(String inputPath) =>
    impl.buildTemporaryEnhancedImagePaths(inputPath);
