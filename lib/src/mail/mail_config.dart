import '../drivers/mail_driver.dart';
import '../support/address.dart';

/// Global mail configuration.
class MailConfig {
  final String defaultConnection;
  final Map<String, MailDriver> mailers;
  final MailAddress? from;

  const MailConfig({
    this.defaultConnection = 'smtp',
    this.mailers = const <String, MailDriver>{},
    this.from,
  });

  MailConfig copyWith({
    String? defaultConnection,
    Map<String, MailDriver>? mailers,
    MailAddress? from,
    bool clearFrom = false,
  }) {
    return MailConfig(
      defaultConnection: defaultConnection ?? this.defaultConnection,
      mailers: mailers ?? this.mailers,
      from: clearFrom ? null : (from ?? this.from),
    );
  }
}
