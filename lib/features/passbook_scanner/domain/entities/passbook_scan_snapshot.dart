import 'package:equatable/equatable.dart';
import 'package:ocr_scanner_app/core/models/bank_details.dart';

final class PassbookScanSnapshot extends Equatable {
  const PassbookScanSnapshot({required this.imagePath, required this.details});

  final String imagePath;
  final BankDetails details;

  @override
  List<Object?> get props => [imagePath, details];
}
