/// Manual Luhn (mod 10) validation — no third-party checksum helpers.
bool isValidCard(String cardNumber) {
  final digits = cardNumber.replaceAll(RegExp(r'\D'), '');
  if (digits.length < 13 || digits.length > 19) return false;

  var sum = 0;
  var shouldDouble = false;
  for (var i = digits.length - 1; i >= 0; i--) {
    final codeUnit = digits.codeUnitAt(i);
    if (codeUnit < 48 || codeUnit > 57) return false;
    var digit = codeUnit - 48;
    if (shouldDouble) {
      digit *= 2;
      if (digit > 9) digit -= 9;
    }
    sum += digit;
    shouldDouble = !shouldDouble;
  }
  return sum % 10 == 0;
}
