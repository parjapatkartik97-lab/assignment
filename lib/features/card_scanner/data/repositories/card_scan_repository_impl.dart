import 'package:ocr_scanner_app/core/error/failures.dart';
import 'package:ocr_scanner_app/core/error/result.dart';
import 'package:ocr_scanner_app/core/parsers/card/card_parser.dart';
import 'package:ocr_scanner_app/features/card_scanner/domain/entities/card_scan_snapshot.dart';
import 'package:ocr_scanner_app/features/card_scanner/domain/repositories/card_scan_repository.dart';
import 'package:ocr_scanner_app/shared/services/ocr_service.dart';

final class CardScanRepositoryImpl implements CardScanRepository {
  CardScanRepositoryImpl({required OcrService ocr, required CardParser parser}) : _ocr = ocr, _parser = parser;

  final OcrService _ocr;
  final CardParser _parser;

  @override
  Future<AppResult<CardScanSnapshot>> processImage(String imagePath) async {
    try {
      final text = await _ocr.recognizeText(imagePath);
      final details = _parser.parseCard(text);
      return Success(CardScanSnapshot(imagePath: imagePath, details: details));
    } catch (e) {
      return FailureResult(OcrFailure('Card OCR failed: $e'));
    }
  }
}
