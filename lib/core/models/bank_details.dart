import 'package:equatable/equatable.dart';

/// Structured output for passbook-style OCR parsing.
final class BankDetails extends Equatable {
  const BankDetails({
    this.accountHolderName,
    this.accountNumber,
    this.ifscCode,
    required this.nameConfidence,
    required this.accountConfidence,
    required this.ifscConfidence,
    required this.overallConfidence,
  });

  final String? accountHolderName;
  final String? accountNumber;
  final String? ifscCode;

  final double nameConfidence;
  final double accountConfidence;
  final double ifscConfidence;
  final double overallConfidence;

  @override
  List<Object?> get props => [
        accountHolderName,
        accountNumber,
        ifscCode,
        nameConfidence,
        accountConfidence,
        ifscConfidence,
        overallConfidence,
      ];
}
