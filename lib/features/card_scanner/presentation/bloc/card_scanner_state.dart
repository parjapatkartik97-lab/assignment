import 'package:equatable/equatable.dart';
import 'package:ocr_scanner_app/core/error/failures.dart';
import 'package:ocr_scanner_app/features/card_scanner/domain/entities/card_scan_snapshot.dart';

sealed class CardScannerState extends Equatable {
  const CardScannerState();

  @override
  List<Object?> get props => [];
}

final class CardScannerIdle extends CardScannerState {
  const CardScannerIdle();
}

final class CardScannerProcessing extends CardScannerState {
  const CardScannerProcessing(this.imagePath, {this.message = 'Running OCR…'});

  final String imagePath;
  final String message;

  @override
  List<Object?> get props => [imagePath, message];
}

final class CardScannerSuccess extends CardScannerState {
  const CardScannerSuccess(this.snapshot);

  final CardScanSnapshot snapshot;

  @override
  List<Object?> get props => [snapshot];
}

final class CardScannerFailure extends CardScannerState {
  const CardScannerFailure(this.failure);

  final Failure failure;

  @override
  List<Object?> get props => [failure];
}
