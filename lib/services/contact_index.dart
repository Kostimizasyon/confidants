/// Pure, dependency-free helpers for phone indexing, T9 name matching, and
/// Samsung One UI-style contact section grouping.
class ContactIndex {
  ContactIndex._();

  /// Section key for names starting with emojis, symbols, or unparsed characters.
  static const String symbolSection = '&';

  /// Section key for names starting with digits (0–9) or ASCII punctuation.
  static const String numberSection = '#';

  /// Letters printed under each dial pad digit.
  static const Map<String, String> keypadLetters = {
    '1': '',
    '2': 'ABC',
    '3': 'DEF',
    '4': 'GHI',
    '5': 'JKL',
    '6': 'MNO',
    '7': 'PQRS',
    '8': 'TUV',
    '9': 'WXYZ',
    '*': '',
    '0': '+',
    '#': '',
  };

  // Folds accented / Turkish Latin letters to their base A–Z letter.
  static const Map<String, String> _latinFold = {
    'ç': 'c', 'ğ': 'g', 'ı': 'i', 'İ': 'i', 'ö': 'o', 'ş': 's', 'ü': 'u',
    'á': 'a', 'à': 'a', 'â': 'a', 'ä': 'a', 'ã': 'a', 'å': 'a',
    'é': 'e', 'è': 'e', 'ê': 'e', 'ë': 'e',
    'í': 'i', 'ì': 'i', 'î': 'i', 'ï': 'i',
    'ó': 'o', 'ò': 'o', 'ô': 'o', 'õ': 'o',
    'ú': 'u', 'ù': 'u', 'û': 'u',
    'ñ': 'n', 'ý': 'y', 'ÿ': 'y',
  };

  static const Map<String, String> _letterToDigit = {
    'a': '2', 'b': '2', 'c': '2',
    'd': '3', 'e': '3', 'f': '3',
    'g': '4', 'h': '4', 'i': '4',
    'j': '5', 'k': '5', 'l': '5',
    'm': '6', 'n': '6', 'o': '6',
    'p': '7', 'q': '7', 'r': '7', 's': '7',
    't': '8', 'u': '8', 'v': '8',
    'w': '9', 'x': '9', 'y': '9', 'z': '9',
  };

  static const String _asciiPunctuation = r'''!"#$%&'()*+,-./:;<=>?@[\]^_`{|}~''';

  // ITU E.164 two-digit country calling codes (including Turkey `90`).
  static const Set<String> _twoDigitCountryCodes = {
    '20', '27', '30', '31', '32', '33', '34', '36', '39',
    '40', '41', '43', '44', '45', '46', '47', '48', '49',
    '51', '52', '53', '54', '55', '56', '57', '58',
    '60', '61', '62', '63', '64', '65', '66',
    '81', '82', '84', '86',
    '90', '91', '92', '93', '94', '95', '98',
  };

  /// Strips spaces and symbols so `+90 (555) 010-99 99` becomes `905550109999`.
  static String normalizePhone(String raw) =>
      raw.replaceAll(RegExp(r'[^0-9]'), '');

  /// Strips everything except characters the dial pad can type.
  static String sanitizeDialInput(String raw) =>
      raw.replaceAll(RegExp(r'[^0-9+*#]'), '');

  /// Formats a phone number with clean readable spacing for display.
  ///
  /// Examples:
  /// - `+905556661122` → `+90 555 666 11 22`
  /// - `05556661122` → `0555 666 11 22`
  /// - `5556661122` → `555 666 11 22`
  /// - `+15551234567` → `+1 555 123 4567`
  /// - `*123#` → `*123#` (service/USSD codes left untouched)
  static String formatPhoneDisplay(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return '';

    // Leave USSD / service codes or alphanumeric labels untouched.
    if (RegExp(r'[^0-9+\s\-().]').hasMatch(trimmed)) {
      return trimmed;
    }

    final hasLeadingPlus = trimmed.startsWith('+');
    // Multiple or misplaced '+' characters cannot be safely reformatted.
    if (trimmed.indexOf('+', hasLeadingPlus ? 1 : 0) != -1) {
      return trimmed;
    }

    final digits = normalizePhone(trimmed);
    if (digits.isEmpty) return hasLeadingPlus ? '+' : trimmed;

    if (hasLeadingPlus) {
      return _formatInternational('+', digits);
    }

    // `00`-prefixed international dialing (e.g. `00905556661122`).
    if (digits.startsWith('00')) {
      final intlDigits = digits.substring(2);
      if (intlDigits.isEmpty) return '00';
      return _formatInternational('00', intlDigits);
    }

    // Short emergency / service numbers (e.g. 112, 155, 182).
    if (digits.length <= 4) {
      return digits;
    }

    // Domestic leading-zero format (e.g. `0555 666 11 22`, `0212 345 67 89`).
    if (digits.startsWith('0') && digits.length <= 11) {
      return _groupDigits(digits, const [4, 3, 2, 2]);
    }

    // 7-digit local / 444 call-center numbers (e.g. `444 12 34`).
    if (digits.length == 7 && digits.startsWith('444')) {
      return _groupDigits(digits, const [3, 2, 2]);
    }

    // 10-digit domestic without leading 0 (e.g. `555 666 11 22`).
    if (digits.length <= 10) {
      return _groupDigits(digits, const [3, 3, 2, 2]);
    }

    // 12-digit Turkish number without '+' (e.g. `905556661122`).
    if (digits.startsWith('90') && digits.length == 12) {
      return '90 ${_groupDigits(digits.substring(2), const [3, 3, 2, 2])}';
    }

    // Generic fallback for longer unprefixed digit sequences.
    return _groupDigits(digits, const [3, 3, 3, 3, 3]);
  }

  static String _formatInternational(String prefix, String digits) {
    if (digits.isEmpty) return prefix;

    // NANP (+1): `+1 555 123 4567` (or `+1 555 0101` for 7-digit local)
    if (digits.startsWith('1')) {
      final rest = digits.substring(1);
      if (rest.isEmpty) return '${prefix}1';
      final pattern = rest.length == 7 ? const [3, 4] : const [3, 3, 4];
      return '${prefix}1 ${_groupDigits(rest, pattern)}';
    }

    // Russia / Kazakhstan (+7): `+7 999 123 45 67`
    if (digits.startsWith('7')) {
      final rest = digits.substring(1);
      if (rest.isEmpty) return '${prefix}7';
      return '${prefix}7 ${_groupDigits(rest, const [3, 3, 2, 2])}';
    }

    if (digits.length <= 2) {
      return '$prefix$digits';
    }

    final cc2 = digits.substring(0, 2);
    if (_twoDigitCountryCodes.contains(cc2)) {
      final rest = digits.substring(2);
      if (rest.isEmpty) return '$prefix$cc2';
      if (cc2 == '90' && rest.length == 11 && rest.startsWith('0')) {
        return '$prefix$cc2 ${_groupDigits(rest, const [4, 3, 2, 2])}';
      }
      final pattern =
          rest.length <= 10 ? const [3, 3, 2, 2] : const [3, 3, 2, 2, 3];
      return '$prefix$cc2 ${_groupDigits(rest, pattern)}';
    }

    if (digits.length <= 3) {
      return '$prefix$digits';
    }

    // 3-digit country calling codes (e.g. `+351`, `+380`, `+971`, `+994`).
    final cc3 = digits.substring(0, 3);
    final rest = digits.substring(3);
    if (rest.isEmpty) return '$prefix$cc3';
    final pattern =
        rest.length == 9 ? const [3, 3, 3] : const [3, 3, 2, 2];
    return '$prefix$cc3 ${_groupDigits(rest, pattern)}';
  }

  static String _groupDigits(String digits, List<int> groups) {
    if (digits.isEmpty) return '';
    final parts = <String>[];
    var cursor = 0;
    for (final size in groups) {
      if (cursor >= digits.length) break;
      final end = cursor + size > digits.length ? digits.length : cursor + size;
      parts.add(digits.substring(cursor, end));
      cursor = end;
    }
    if (cursor < digits.length) {
      parts.add(digits.substring(cursor));
    }
    return parts.join(' ');
  }

  /// Folds a single character to lowercase base Latin (`Ş` → `s`).
  static String foldChar(String char) {
    if (char == 'İ') return 'i';
    final lower = char.toLowerCase();
    return _latinFold[lower] ?? lower;
  }

  /// Folds a whole string for accent-insensitive sorting.
  static String foldString(String raw) =>
      raw.split('').map(foldChar).join();

  /// Converts a name into its T9 digit form, keeping word boundaries as spaces.
  /// `Ali Şahin` → `254 72446`.
  static String toT9(String name) {
    final buffer = StringBuffer();
    for (final char in name.trim().split('')) {
      if (char.trim().isEmpty) {
        if (buffer.isNotEmpty && !buffer.toString().endsWith(' ')) {
          buffer.write(' ');
        }
        continue;
      }
      final folded = foldChar(char);
      final digit = _letterToDigit[folded];
      if (digit != null) {
        buffer.write(digit);
      } else if (RegExp(r'[0-9]').hasMatch(folded)) {
        buffer.write(folded);
      }
    }
    return buffer.toString().trim();
  }

  /// Returns `&`, `A`–`Z`, or `#` following the Samsung One UI ordering rules.
  static String sectionKeyFor(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return symbolSection;

    final firstRune = trimmed.runes.first;
    final firstChar = String.fromCharCode(firstRune);

    if (RegExp(r'[0-9]').hasMatch(firstChar) ||
        _asciiPunctuation.contains(firstChar)) {
      return numberSection;
    }

    final folded = foldChar(firstChar);
    if (RegExp(r'^[a-z]$').hasMatch(folded)) {
      return folded.toUpperCase();
    }

    return symbolSection;
  }

  /// Sort weight: `&` first, `A`–`Z` in the middle, `#` last.
  static int sectionOrder(String key) {
    if (key == symbolSection) return 0;
    if (key == numberSection) return 27;
    return key.codeUnitAt(0) - 64; // 'A' -> 1 ... 'Z' -> 26
  }

  /// Groups items into ordered sections, sorting each section by folded name.
  static List<MapEntry<String, List<T>>> groupBySection<T>(
    Iterable<T> items,
    String Function(T item) nameOf,
  ) {
    final grouped = <String, List<T>>{};
    for (final item in items) {
      grouped.putIfAbsent(sectionKeyFor(nameOf(item)), () => []).add(item);
    }

    for (final list in grouped.values) {
      list.sort(
        (a, b) => foldString(nameOf(a).trim())
            .compareTo(foldString(nameOf(b).trim())),
      );
    }

    final entries = grouped.entries.toList()
      ..sort((a, b) => sectionOrder(a.key).compareTo(sectionOrder(b.key)));
    return entries;
  }

  /// Returns the A–Z initial to render in an avatar, or `null` when the name
  /// starts with an emoji, symbol, or digit.
  static String? avatarInitialFor(String name) {
    final key = sectionKeyFor(name);
    if (key == symbolSection || key == numberSection) return null;
    return String.fromCharCode(name.trim().runes.first).toUpperCase();
  }
}
