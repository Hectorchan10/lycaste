import '../attachments/attachment.dart';
import '../drivers/mail_driver.dart';
import '../drivers/smtp/smtp_driver.dart';
import '../support/address.dart';
import '../testing/fake_mailer.dart';
import 'mail_config.dart';
import 'mail_message.dart';
import 'mailer_manager.dart';
import 'pending_mail.dart';

/// Static facade for sending emails.
///
/// Configure once, then use [Mail.to] or [Mail.send].
class Mail {
  static MailerManager _manager = MailerManager();
  static ArrayMailDriver? _fakeDriver;

  Mail._();

  /// The underlying mailer manager.
  static MailerManager get manager => _manager;

  /// Replaces the global manager (useful for advanced setups/tests).
  static void setManager(MailerManager manager) {
    _manager = manager;
  }

  /// Configures mail from a [MailConfig].
  static void configureConfig(MailConfig config) {
    _manager.configure(config);
  }

  /// Configures mail using a Laravel-like map.
  ///
  /// Example:
  /// ```dart
  /// Mail.configure({
  ///   'default': 'smtp',
  ///   'mailers': {'smtp': SmtpMailerDriver(...)},
  ///   'from': 'no-reply@example.com',
  /// });
  /// ```
  static void configure(Map<String, Object?> config) {
    _manager.configureFromMap(config);
  }

  /// Simple SMTP configuration helper.
  static void configureSmtp({
    required String host,
    int port = 587,
    String? username,
    String? password,
    bool ssl = false,
    bool allowInsecure = false,
    Object? from,
    String connection = 'smtp',
  }) {
    _manager.configure(
      MailConfig(
        defaultConnection: connection,
        mailers: <String, MailDriver>{
          connection: SmtpDriver.host(
            host: host,
            port: port,
            username: username,
            password: password,
            ssl: ssl,
            allowInsecure: allowInsecure,
          ),
        },
        from: from == null ? null : MailAddress.parse(from),
      ),
    );
  }

  /// Resets global state (drivers config and fake state).
  static void reset() {
    _fakeDriver = null;
    _manager = MailerManager();
  }

  /// Closes configured mail drivers.
  static Future<void> close() => _manager.close();

  /// Starts composing a message to [recipients].
  ///
  /// [recipients] can be a `String`, `MailAddress`, or an `Iterable` of them.
  static PendingMail to(Object recipients) {
    return PendingMail(_manager).to(recipients);
  }

  /// Starts composing a message using a specific connection.
  static PendingMail connection(String name) {
    return PendingMail(_manager).connection(name);
  }

  /// Sends a raw message without creating a [Mailable].
  static Future<SendResult> send({
    required Object to,
    required String subject,
    String? html,
    String? text,
    Object? from,
    Object? cc,
    Object? bcc,
    Object? replyTo,
    Map<String, String>? headers,
    List<Attachment>? attachments,
    MailPriority priority = MailPriority.normal,
    String? connection,
  }) {
    final pending = PendingMail(_manager).to(to);
    if (cc != null) pending.cc(cc);
    if (bcc != null) pending.bcc(bcc);
    if (replyTo != null) pending.replyTo(replyTo);
    if (from != null) pending.from(from);
    if (headers != null) pending.headers(headers);
    if (attachments != null) pending.attachMany(attachments);
    pending.priority(priority);
    if (connection != null) pending.connection(connection);
    return pending.sendMessage(subject: subject, html: html, text: text);
  }

  /// Enables fake mode and captures sent messages in memory.
  ///
  /// Returns the [ArrayMailDriver] for assertions and failure simulation.
  /// If no default "from" is configured, a test sender is used.
  static ArrayMailDriver fake({
    String connection = 'array',
    Object? from,
  }) {
    final driver = ArrayMailDriver(name: connection);
    _fakeDriver = driver;
    final resolvedFrom = from != null
        ? MailAddress.parse(from)
        : (_manager.config.from ??
            const MailAddress('test@example.com', 'Lycaste Test'));
    _manager.configure(
      MailConfig(
        defaultConnection: connection,
        mailers: <String, MailDriver>{connection: driver},
        from: resolvedFrom,
      ),
    );
    return driver;
  }

  /// The active fake driver, if [fake] was called.
  static ArrayMailDriver? get fakeDriver => _fakeDriver;

  /// Messages sent through the active fake driver.
  static List<SentMessage> sent() {
    final fake = _fakeDriver;
    if (fake == null) {
      return const <SentMessage>[];
    }
    return fake.sent;
  }

  /// Clears recorded sent messages from the active fake driver.
  static void clearSent() {
    _fakeDriver?.reset();
  }
}
