import 'package:ocr_scanner_app/core/error/result.dart';
import 'package:ocr_scanner_app/features/passbook_scanner/domain/entities/passbook_scan_snapshot.dart';

abstract interface class PassbookScanRepository {
  Future<AppResult<PassbookScanSnapshot>> processImage(String imagePath);
}
