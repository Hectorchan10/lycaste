import '../exceptions/mail_exceptions.dart';
import '../mail/mail_message.dart';
import 'mail_driver.dart';

/// A driver that tries multiple drivers in order until one succeeds.
class FailoverMailDriver implements MailDriver {
  final List<MailDriver> drivers;
  final String _name;

  FailoverMailDriver(this.drivers, {String name = 'failover'}) : _name = name;

  @override
  String get name => _name;

  @override
  Future<SendResult> send(MailMessage message) async {
    if (drivers.isEmpty) {
      throw const MailConfigurationException(
        'FailoverMailDriver has no drivers configured.',
      );
    }

    Object? lastError;
    StackTrace? lastStackTrace;
    for (final driver in drivers) {
      try {
        final result = await driver.send(message);
        return SendResult(
          success: result.success,
          driver: name,
          messageId: result.messageId,
          sentAt: result.sentAt,
          metadata: {
            ...result.metadata,
            'failoverDriver': driver.name,
          },
        );
      } catch (e, st) {
        lastError = e;
        lastStackTrace = st;
      }
    }

    throw MailTransportException(
      'All failover drivers failed to send the message.',
      cause: lastError,
      stackTrace: lastStackTrace,
    );
  }

  @override
  Future<void> close() async {
    for (final driver in drivers) {
      await driver.close();
    }
  }
}
