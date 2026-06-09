class MobileUtils {
  /// Returns a WhatsApp-ready number in international format (digits only),
  /// e.g. `919876543210`, `447700900123`, `12025550123`.
  ///
  /// - Accepts `+` / spaces / dashes / brackets (they are stripped)
  /// - Accepts `00` prefix (converted)
  /// - If exactly 10 digits are provided, defaults to India (`91`)
  /// - Valid length range: 8..15 digits (typical E.164 max is 15)
  static String? normalizeWhatsAppNumber(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) {
      return null;
    }

    var digits = trimmed.replaceAll(RegExp(r'[^0-9]'), '');

    // Convert international "00" prefix to plain country-code digits.
    if (digits.startsWith('00')) {
      digits = digits.substring(2);
    }

    // India convenience: if user typed only 10 digits, assume IN (+91).
    if (digits.length == 10) {
      digits = '91$digits';
    }

    // Common India case already includes 91.
    if (digits.startsWith('91') && digits.length == 12) {
      return digits;
    }

    if (digits.length < 8 || digits.length > 15) {
      return null;
    }

    return digits;
  }
}
