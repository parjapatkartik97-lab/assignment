import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:ocr_scanner_app/features/card_scanner/domain/repositories/card_scan_repository.dart';
import 'package:ocr_scanner_app/features/card_scanner/presentation/bloc/card_scanner_state.dart';

final class CardScannerCubit extends Cubit<CardScannerState> {
  CardScannerCubit(this._repository) : super(const CardScannerIdle());

  final CardScanRepository _repository;

  Future<void> processCapturedImage(String imagePath) async {
    emit(CardScannerProcessing(imagePath));
    final result = await _repository.processImage(imagePath);
    result.fold(
      onSuccess: (snapshot) => emit(CardScannerSuccess(snapshot)),
      onFailure: (failure) => emit(CardScannerFailure(failure)),
    );
  }

  void reset() => emit(const CardScannerIdle());
}
