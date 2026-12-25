/// Configuration for the SMTP driver.
class SmtpConfig {
  final String host;
  final int port;
  final String? username;
  final String? password;
  final bool ssl;
  final bool allowInsecure;
  final bool ignoreBadCertificate;
  final String? name;
  final Duration timeout;

  const SmtpConfig({
    required this.host,
    this.port = 587,
    this.username,
    this.password,
    this.ssl = false,
    this.allowInsecure = false,
    this.ignoreBadCertificate = false,
    this.name,
    this.timeout = const Duration(seconds: 30),
  });

  /// Convenience constructor for common SMTPS (implicit TLS, usually port 465).
  const SmtpConfig.ssl({
    required this.host,
    this.port = 465,
    this.username,
    this.password,
    this.allowInsecure = false,
    this.ignoreBadCertificate = false,
    this.name,
    this.timeout = const Duration(seconds: 30),
  }) : ssl = true;

  bool get hasCredentials =>
      username != null && username!.isNotEmpty && password != null;
}
