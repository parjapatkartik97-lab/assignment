import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:ocr_scanner_app/features/passbook_scanner/domain/repositories/passbook_scan_repository.dart';
import 'package:ocr_scanner_app/features/passbook_scanner/presentation/bloc/passbook_scanner_state.dart';

final class PassbookScannerCubit extends Cubit<PassbookScannerState> {
  PassbookScannerCubit(this._repository) : super(const PassbookScannerIdle());

  final PassbookScanRepository _repository;

  Future<void> processPickedImage(String imagePath) async {
    emit(PassbookScannerProcessing(imagePath));
    final result = await _repository.processImage(imagePath);
    result.fold(
      onSuccess: (snapshot) => emit(PassbookScannerSuccess(snapshot)),
      onFailure: (failure) => emit(PassbookScannerFailure(failure)),
    );
  }

  void reset() => emit(const PassbookScannerIdle());
}
