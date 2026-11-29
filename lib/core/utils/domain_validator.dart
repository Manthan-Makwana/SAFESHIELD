abstract final class DomainValidator {
  static final RegExp _labelRegex = RegExp(r'^[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?$');
  static final RegExp _ipv4Regex = RegExp(r'^\d{1,3}(?:\.\d{1,3}){3}$');

  /// Normalizes a raw domain, URL, or wildcard rule into a canonical lowercase hostname.
  /// Returns `null` if invalid.
  static String? normalize(String? raw) {
    if (raw == null) return null;
    var candidate = raw.trim();
    if (candidate.isEmpty) return null;

    final schemeIdx = candidate.indexOf('://');
    if (schemeIdx >= 0) {
      candidate = candidate.substring(schemeIdx + 3);
    }
    if (candidate.startsWith('||')) {
      candidate = candidate.substring(2);
    }
    if (candidate.startsWith('*.')) {
      candidate = candidate.substring(2);
    } else if (candidate.startsWith('.')) {
      candidate = candidate.substring(1);
    }

    final atIdx = candidate.indexOf('@');
    if (atIdx >= 0) {
      candidate = candidate.substring(atIdx + 1);
    }
    final cutMatch = RegExp(r'[/\?#\^\s]').firstMatch(candidate);
    if (cutMatch != null) {
      candidate = candidate.substring(0, cutMatch.start);
    }

    final colonIdx = candidate.indexOf(':');
    if (colonIdx >= 0) {
      candidate = candidate.substring(0, colonIdx);
    }

    while (candidate.endsWith('.')) {
      candidate = candidate.substring(0, candidate.length - 1);
    }
    candidate = candidate.trim().toLowerCase();
    if (candidate.isEmpty || candidate.length > 253) return null;
    if (_ipv4Regex.hasMatch(candidate)) return null;

    final labels = candidate.split('.');
    if (labels.length < 2) return null;
    for (final label in labels) {
      if (!_labelRegex.hasMatch(label)) {
        // Allow simple non-ASCII unicode labels here (native IDN converts to punycode)
        final hasUnicode = label.runes.any((r) => r > 127);
        if (!hasUnicode || label.isEmpty || label.length > 63 || label.contains(' ')) {
          return null;
        }
      }
    }
    return candidate;
  }

  /// Parses bulk multi-line text (plain domains, hosts lines, CSV/newline separated).
  static ({List<String> valid, List<String> invalidLines}) parseBulkInput(String raw) {
    final validSet = <String>{};
    final invalid = <String>[];

    for (final rawLine in raw.split(RegExp(r'[\r\n,;]+'))) {
      final line = rawLine.trim();
      if (line.isEmpty || line.startsWith('#') || line.startsWith('!')) continue;

      final parts = line.split(RegExp(r'\s+'));
      final token = (parts.length >= 2 &&
              (parts[0] == '0.0.0.0' ||
                  parts[0] == '127.0.0.1' ||
                  parts[0] == '::' ||
                  parts[0] == '::1'))
          ? parts[1]
          : parts[0];

      final norm = normalize(token);
      if (norm == null ||
          norm == 'localhost' ||
          norm == 'localhost.localdomain') {
        invalid.add(line);
      } else {
        validSet.add(norm);
      }
    }
    return (valid: validSet.toList()..sort(), invalidLines: invalid);
  }

  static bool isValidIpLiteral(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return false;
    final ipv4 = RegExp(
      r'^((25[0-5]|2[0-4]\d|[01]?\d\d?)\.){3}(25[0-5]|2[0-4]\d|[01]?\d\d?)$',
    );
    if (ipv4.hasMatch(trimmed)) return true;
    return trimmed.contains(':') &&
        RegExp(r'^[0-9a-fA-F:]+$').hasMatch(trimmed);
  }
}
