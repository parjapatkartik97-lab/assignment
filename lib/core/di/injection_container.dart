import 'package:get_it/get_it.dart';
import 'package:ocr_scanner_app/core/parsers/card/card_parser.dart';
import 'package:ocr_scanner_app/core/parsers/passbook/passbook_parser.dart';
import 'package:ocr_scanner_app/features/card_scanner/data/repositories/card_scan_repository_impl.dart';
import 'package:ocr_scanner_app/features/card_scanner/domain/repositories/card_scan_repository.dart';
import 'package:ocr_scanner_app/features/passbook_scanner/data/repositories/passbook_scan_repository_impl.dart';
import 'package:ocr_scanner_app/features/passbook_scanner/domain/repositories/passbook_scan_repository.dart';
import 'package:ocr_scanner_app/shared/services/mlkit_ocr_service.dart';
import 'package:ocr_scanner_app/shared/services/ocr_service.dart';

final sl = GetIt.instance;

Future<void> configureDependencies() async {
  if (sl.isRegistered<OcrService>()) return;

  sl.registerLazySingleton<OcrService>(() => MlKitOcrService());
  sl.registerLazySingleton<CardParser>(() => CardParser());
  sl.registerLazySingleton<PassbookParser>(() => PassbookParser());

  sl.registerLazySingleton<CardScanRepository>(
    () => CardScanRepositoryImpl(ocr: sl(), parser: sl()),
  );
  sl.registerLazySingleton<PassbookScanRepository>(
    () => PassbookScanRepositoryImpl(ocr: sl(), parser: sl()),
  );
}

Future<void> disposeDependencies() async {
  final ocr = sl<OcrService>();
  await ocr.dispose();
  await sl.reset(dispose: true);
}
