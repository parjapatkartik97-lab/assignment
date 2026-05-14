import 'package:ocr_scanner_app/core/error/result.dart';
import 'package:ocr_scanner_app/features/card_scanner/domain/entities/card_scan_snapshot.dart';

abstract interface class CardScanRepository {
  Future<AppResult<CardScanSnapshot>> processImage(String imagePath);
}
