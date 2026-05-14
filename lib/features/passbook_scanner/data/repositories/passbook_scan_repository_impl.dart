import 'package:ocr_scanner_app/core/error/failures.dart';
import 'package:ocr_scanner_app/core/error/result.dart';
import 'package:ocr_scanner_app/core/parsers/passbook/passbook_parser.dart';
import 'package:ocr_scanner_app/features/passbook_scanner/domain/entities/passbook_scan_snapshot.dart';
import 'package:ocr_scanner_app/features/passbook_scanner/domain/repositories/passbook_scan_repository.dart';
import 'package:ocr_scanner_app/shared/services/ocr_service.dart';

final class PassbookScanRepositoryImpl implements PassbookScanRepository {
  PassbookScanRepositoryImpl({required OcrService ocr, required PassbookParser parser}) : _ocr = ocr, _parser = parser;

  final OcrService _ocr;
  final PassbookParser _parser;

  @override
  Future<AppResult<PassbookScanSnapshot>> processImage(String imagePath) async {
    try {
      final text = await _ocr.recognizeText(imagePath);
      final details = _parser.parsePassbook(text);
      return Success(PassbookScanSnapshot(imagePath: imagePath, details: details));
    } catch (e) {
      return FailureResult(OcrFailure('Passbook OCR failed: $e'));
    }
  }
}
