import 'package:equatable/equatable.dart';
import 'package:ocr_scanner_app/core/error/failures.dart';
import 'package:ocr_scanner_app/features/passbook_scanner/domain/entities/passbook_scan_snapshot.dart';

sealed class PassbookScannerState extends Equatable {
  const PassbookScannerState();

  @override
  List<Object?> get props => [];
}

final class PassbookScannerIdle extends PassbookScannerState {
  const PassbookScannerIdle();
}

final class PassbookScannerProcessing extends PassbookScannerState {
  const PassbookScannerProcessing(this.imagePath, {this.message = 'Running OCR…'});

  final String imagePath;
  final String message;

  @override
  List<Object?> get props => [imagePath, message];
}

final class PassbookScannerSuccess extends PassbookScannerState {
  const PassbookScannerSuccess(this.snapshot);

  final PassbookScanSnapshot snapshot;

  @override
  List<Object?> get props => [snapshot];
}

final class PassbookScannerFailure extends PassbookScannerState {
  const PassbookScannerFailure(this.failure);

  final Failure failure;

  @override
  List<Object?> get props => [failure];
}
