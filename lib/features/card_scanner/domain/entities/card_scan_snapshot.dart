import 'package:equatable/equatable.dart';
import 'package:ocr_scanner_app/core/models/card_details.dart';

final class CardScanSnapshot extends Equatable {
  const CardScanSnapshot({required this.imagePath, required this.details});

  final String imagePath;
  final CardDetails details;

  @override
  List<Object?> get props => [imagePath, details];
}
