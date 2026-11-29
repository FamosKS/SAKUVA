/// Formats and parses integer Indonesian Rupiah amounts without floating point.
abstract final class RupiahFormatter {
  static String _groupThousands(String digits) {
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      final remaining = digits.length - i;
      if (i > 0 && remaining % 3 == 0) {
        buffer.write('.');
      }
      buffer.write(digits[i]);
    }
    return buffer.toString();
  }

  static String format(int amount, {bool showPlus = false}) {
    final formattedAbs = _groupThousands(amount.abs().toString());
    if (amount < 0) {
      return '-Rp$formattedAbs';
    }
    if (amount > 0 && showPlus) {
      return '+Rp$formattedAbs';
    }
    return 'Rp$formattedAbs';
  }

  static int? parse(
    String raw, {
    bool allowZero = false,
    bool allowNegative = false,
  }) {
    var working = raw.trim();
    if (working.isEmpty) {
      return null;
    }

    var negative = false;
    if (working.startsWith('-')) {
      negative = true;
      working = working.substring(1).trim();
    }

    final rpPrefix = RegExp(r'^rp(?:\s+|(?=[-0-9]))', caseSensitive: false);
    if (rpPrefix.hasMatch(working)) {
      working = working.substring(2).trim();
      if (working.startsWith('-')) {
        if (negative) {
          return null;
        }
        negative = true;
        working = working.substring(1).trim();
      }
    }

    if (working.isEmpty) {
      return null;
    }

    final plainDigits = RegExp(r'^\d+$').hasMatch(working);
    final groupedDigits = RegExp(r'^\d{1,3}(\.\d{3})+$').hasMatch(working);
    if (!plainDigits && !groupedDigits) {
      return null;
    }

    final parsed = int.tryParse(working.replaceAll('.', ''));
    if (parsed == null) {
      return null;
    }

    final signed = negative && parsed != 0 ? -parsed : parsed;
    if (signed < 0 && !allowNegative) {
      return null;
    }
    if (signed == 0 && !allowZero) {
      return null;
    }
    return signed;
  }
}
