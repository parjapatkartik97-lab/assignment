import 'package:equatable/equatable.dart';

/// Structured output for payment card OCR parsing.
final class CardDetails extends Equatable {
  const CardDetails({
    this.validatedCardNumber,
    required this.maskedNumber,
    this.expiryDisplay,
    this.holderName,
    required this.numberConfidence,
    required this.expiryConfidence,
    required this.nameConfidence,
    required this.overallConfidence,
  });

  /// Digits-only PAN when Luhn passes; otherwise null.
  final String? validatedCardNumber;

  /// Display-ready mask, e.g. `XXXX XXXX XXXX 1234` when validated.
  final String maskedNumber;

  /// Normalized `MM/YY` when confident enough.
  final String? expiryDisplay;

  final String? holderName;

  final double numberConfidence;
  final double expiryConfidence;
  final double nameConfidence;

  /// Conservative aggregate used for UX hints.
  final double overallConfidence;

  bool get hasValidatedNumber => validatedCardNumber != null;

  @override
  List<Object?> get props => [
        validatedCardNumber,
        maskedNumber,
        expiryDisplay,
        holderName,
        numberConfidence,
        expiryConfidence,
        nameConfidence,
        overallConfidence,
      ];
}

String maskCardNumber(String digits) {
  final clean = digits.replaceAll(RegExp(r'\D'), '');
  if (clean.length < 4) return '—';
  final last4 = clean.substring(clean.length - 4);
  final groups = <String>[];
  final prefixLen = clean.length - 4;
  var remaining = prefixLen;
  while (remaining > 0) {
    final take = remaining >= 4 ? 4 : remaining;
    groups.add('X' * take);
    remaining -= take;
  }
  return '${groups.join(' ')} $last4'.trim();
}
