/// Base exception for all Lycaste mail errors.
class MailException implements Exception {
  final String message;
  final Object? cause;
  final StackTrace? stackTrace;

  const MailException(this.message, {this.cause, this.stackTrace});

  @override
  String toString() {
    final buffer = StringBuffer('$runtimeType: $message');
    if (cause != null) {
      buffer.write(' (cause: $cause)');
    }
    return buffer.toString();
  }
}

/// Thrown when the mail system is misconfigured.
class MailConfigurationException extends MailException {
  const MailConfigurationException(super.message,
      {super.cause, super.stackTrace});
}

/// Thrown when a transport/driver fails to send a message.
class MailTransportException extends MailException {
  const MailTransportException(super.message, {super.cause, super.stackTrace});
}

/// Thrown when message data is invalid.
class MailValidationException extends MailException {
  const MailValidationException(super.message, {super.cause, super.stackTrace});
}

/// Thrown when an attachment cannot be read or is invalid.
class MailAttachmentException extends MailException {
  const MailAttachmentException(super.message, {super.cause, super.stackTrace});
}
