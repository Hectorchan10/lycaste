import '../exceptions/mail_exceptions.dart';

/// Represents an email address with an optional display name.
class MailAddress {
  final String address;
  final String? name;

  const MailAddress(this.address, [this.name]);

  /// Parses a value that can be a [MailAddress], a raw email string, or a
  /// map with `address` and optional `name`.
  ///
  /// Supported string formats:
  /// - `email@example.com`
  /// - `Name <email@example.com>`
  /// - `"Name" <email@example.com>`
  static final RegExp _parsePattern = RegExp(r'^(.*)<([^<>]+)>\s*$');
  static final RegExp _localAllowed =
      RegExp(r"^[A-Za-z0-9.!#$%&'*+/=?^_`{|}~-]+$");
  static final RegExp _domainAllowed = RegExp(r'^[A-Za-z0-9.-]+$');

  factory MailAddress.parse(Object value) {
    if (value is MailAddress) return value;
    if (value is String) {
      final trimmed = value.trim();
      final match = _parsePattern.firstMatch(trimmed);
      if (match != null) {
        var name = match.group(1)!.trim();
        final address = match.group(2)!.trim();
        if (name.startsWith('"') && name.endsWith('"') && name.length >= 2) {
          name = name
              .substring(1, name.length - 1)
              .replaceAll(r'\"', '"')
              .replaceAll(r'\\', r'\');
        }
        return MailAddress(address, name.isEmpty ? null : name);
      }
      return MailAddress(trimmed);
    }
    if (value is Map) {
      final address = value['address']?.toString();
      final name = value['name']?.toString();
      if (address == null || address.trim().isEmpty) {
        throw const MailValidationException(
          'Address map must contain a non-empty "address".',
        );
      }
      return MailAddress(address, name);
    }
    throw MailValidationException('Invalid address value: $value');
  }

  /// Returns the formatted address (e.g. `"Name" <email@example.com>`).
  String get formatted {
    final displayName = name?.trim();
    if (displayName == null || displayName.isEmpty) return address;
    return '${_quoteName(displayName)} <$address>';
  }

  static String _quoteName(String name) {
    final escaped = name.replaceAll('\\', '\\\\').replaceAll('"', '\\"');
    return '"$escaped"';
  }

  /// Validates the address and throws [MailValidationException] if invalid.
  void validate({String field = 'address'}) {
    final value = address.trim();
    if (value.isEmpty) {
      throw MailValidationException('Email $field cannot be empty.');
    }
    _rejectHeaderInjection(value, field: field);
    if (name != null) {
      _rejectHeaderInjection(name!, field: '$field name');
    }

    // Practical validation: local@domain, no spaces, domain has a dot,
    // no obviously dangerous characters. The transport performs its own
    // checks as well.
    final atIndex = value.lastIndexOf('@');
    if (atIndex <= 0 || atIndex == value.length - 1) {
      throw MailValidationException('Invalid email $field: "$value".');
    }
    final local = value.substring(0, atIndex);
    final domain = value.substring(atIndex + 1);
    if (local.contains(' ') || domain.contains(' ')) {
      throw MailValidationException('Invalid email $field: "$value".');
    }
    if (!domain.contains('.') ||
        domain.startsWith('.') ||
        domain.endsWith('.')) {
      throw MailValidationException('Invalid email $field: "$value".');
    }
    if (domain.contains('..') || local.contains('..')) {
      throw MailValidationException('Invalid email $field: "$value".');
    }
    // Allow only safe local chars and domain chars.
    if (!_localAllowed.hasMatch(local) || !_domainAllowed.hasMatch(domain)) {
      // Quoted local-parts are rare and risky for header injection;
      // keep validation practical and safe by rejecting them here.
      throw MailValidationException('Invalid email $field: "$value".');
    }
  }

  static void _rejectHeaderInjection(String value, {required String field}) {
    if (value.contains('\r') ||
        value.contains('\n') ||
        value.contains('\x00')) {
      throw MailValidationException(
        'Invalid $field: control characters are not allowed.',
      );
    }
  }

  @override
  String toString() => formatted;

  @override
  bool operator ==(Object other) {
    return other is MailAddress &&
        other.address.toLowerCase() == address.toLowerCase() &&
        other.name == name;
  }

  @override
  int get hashCode => Object.hash(address.toLowerCase(), name);
}
