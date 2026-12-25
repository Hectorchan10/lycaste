import '../drivers/mail_driver.dart';
import '../exceptions/mail_exceptions.dart';
import '../support/address.dart';
import '../templates/template_renderer.dart';
import 'mail_config.dart';
import 'mail_message.dart';

/// Resolves mail drivers/connections and sends messages.
class MailerManager {
  MailConfig _config;
  final TemplateRenderer renderer;

  MailerManager({
    MailConfig config = const MailConfig(),
    TemplateRenderer? renderer,
  })  : _config = config,
        renderer = renderer ?? const TemplateRenderer();

  MailConfig get config => _config;

  void configure(MailConfig config) {
    _config = config;
  }

  /// Configures from a Laravel-like map.
  ///
  /// Supported keys:
  /// - `default`: default connection name.
  /// - `mailers`: `Map<String, MailDriver>`.
  /// - `from`: `String`, `MailAddress`, or `{'address':..., 'name':...}`.
  void configureFromMap(Map<String, Object?> map) {
    final defaultConnection =
        (map['default'] as String?) ?? _config.defaultConnection;

    final mailersRaw = map['mailers'];
    final mailers = <String, MailDriver>{..._config.mailers};
    if (mailersRaw is Map) {
      for (final entry in mailersRaw.entries) {
        final key = entry.key.toString();
        final value = entry.value;
        if (value is! MailDriver) {
          throw MailConfigurationException(
            'Mailer "$key" must implement MailDriver, got ${value.runtimeType}.',
          );
        }
        mailers[key] = value;
      }
    }

    MailAddress? from = _config.from;
    if (map.containsKey('from')) {
      from = _parseFrom(map['from']);
    }

    _config = MailConfig(
      defaultConnection: defaultConnection,
      mailers: mailers,
      from: from,
    );
  }

  static MailAddress? _parseFrom(Object? value) {
    if (value == null) return null;
    return MailAddress.parse(value);
  }

  MailDriver driver([String? connection]) {
    final name = connection ?? _config.defaultConnection;
    final driver = _config.mailers[name];
    if (driver == null) {
      final available = _config.mailers.keys.toList()..sort();
      throw MailConfigurationException(
        'Mail driver "$name" is not configured. Available: ${available.isEmpty ? '(none)' : available.join(', ')}.',
      );
    }
    return driver;
  }

  String connectionName([String? connection]) =>
      connection ?? _config.defaultConnection;

  /// Sends a pre-built [MailMessage].
  Future<SendResult> sendMessage(
    MailMessage message, {
    String? connection,
  }) async {
    final resolved = _applyDefaults(message);
    await resolved.validate();
    return driver(connection).send(resolved);
  }

  MailMessage _applyDefaults(MailMessage message) {
    if (message.from != null) return message;

    final defaultFrom = _config.from;
    if (defaultFrom == null) {
      throw const MailConfigurationException(
        'No sender address was configured. Set a default "from" in MailConfig or provide one in the message/mailable.',
      );
    }

    final copy = message.copy();
    copy.from = defaultFrom;
    return copy;
  }

  /// Closes all configured drivers.
  Future<void> close() async {
    for (final driver in _config.mailers.values) {
      await driver.close();
    }
  }
}
