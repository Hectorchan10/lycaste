import '../mail/mail_message.dart';

/// Result returned by a [MailDriver] after a successful send attempt.
class SendResult {
  final bool success;
  final String? messageId;
  final String driver;
  final DateTime sentAt;
  final Map<String, dynamic> metadata;

  SendResult({
    required this.success,
    required this.driver,
    DateTime? sentAt,
    this.messageId,
    Map<String, dynamic>? metadata,
  })  : sentAt = sentAt ?? DateTime.now(),
        metadata = metadata ?? const <String, dynamic>{};

  @override
  String toString() {
    return 'SendResult(success: $success, driver: $driver, messageId: $messageId, sentAt: $sentAt)';
  }
}

/// Common interface for all mail transport drivers.
abstract interface class MailDriver {
  /// A human-readable driver name (e.g. `smtp`, `array`).
  String get name;

  /// Sends a normalized [MailMessage].
  Future<SendResult> send(MailMessage message);

  /// Releases resources held by the driver (connections, clients, etc.).
  Future<void> close() async {}
}
