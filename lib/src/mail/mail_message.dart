import '../attachments/attachment.dart';
import '../exceptions/mail_exceptions.dart';
import '../support/address.dart';

/// Message priority hint.
enum MailPriority {
  lowest(5),
  low(4),
  normal(3),
  high(2),
  highest(1);

  final int value;
  const MailPriority(this.value);
}

/// A normalized email message that can be sent by a [MailDriver].
class MailMessage {
  MailAddress? from;
  final List<MailAddress> to;
  final List<MailAddress> cc;
  final List<MailAddress> bcc;
  final List<MailAddress> replyTo;
  String? subject;
  String? html;
  String? text;
  final Map<String, String> headers;
  final List<Attachment> attachments;
  MailPriority priority;

  MailMessage({
    this.from,
    List<MailAddress>? to,
    List<MailAddress>? cc,
    List<MailAddress>? bcc,
    List<MailAddress>? replyTo,
    this.subject,
    this.html,
    this.text,
    Map<String, String>? headers,
    List<Attachment>? attachments,
    this.priority = MailPriority.normal,
  })  : to = to ?? <MailAddress>[],
        cc = cc ?? <MailAddress>[],
        bcc = bcc ?? <MailAddress>[],
        replyTo = replyTo ?? <MailAddress>[],
        headers = headers ?? <String, String>{},
        attachments = attachments ?? <Attachment>[];

  bool get hasRecipients => to.isNotEmpty || cc.isNotEmpty || bcc.isNotEmpty;

  bool get hasContent =>
      (html != null && html!.trim().isNotEmpty) ||
      (text != null && text!.trim().isNotEmpty);

  /// Validates the message and throws [MailValidationException] or
  /// [MailAttachmentException] when invalid.
  Future<void> validate({int maxAttachmentBytes = 20 * 1024 * 1024}) async {
    if (!hasRecipients) {
      throw const MailValidationException(
        'The message must have at least one recipient (to, cc, or bcc).',
      );
    }
    if (!hasContent) {
      throw const MailValidationException(
        'The message must have HTML or plain text content.',
      );
    }

    from?.validate(field: 'from');
    for (final address in to) {
      address.validate(field: 'to');
    }
    for (final address in cc) {
      address.validate(field: 'cc');
    }
    for (final address in bcc) {
      address.validate(field: 'bcc');
    }
    for (final address in replyTo) {
      address.validate(field: 'replyTo');
    }

    _validateSubject();
    _validateHeaders();

    for (final attachment in attachments) {
      await attachment.validate(maxBytes: maxAttachmentBytes);
    }
  }

  void _validateSubject() {
    final value = subject;
    if (value == null) return;
    if (value.contains('\r') ||
        value.contains('\n') ||
        value.contains('\x00')) {
      throw const MailValidationException(
        'Subject cannot contain control line breaks.',
      );
    }
  }

  void _validateHeaders() {
    const reserved = {
      'from',
      'to',
      'cc',
      'bcc',
      'subject',
      'date',
      'mime-version',
      'content-type',
      'content-transfer-encoding',
      'reply-to',
      'sender',
      'message-id',
    };

    for (final entry in headers.entries) {
      final name = entry.key.trim();
      final value = entry.value;
      if (name.isEmpty) {
        throw const MailValidationException('Header name cannot be empty.');
      }
      if (name.contains(':') ||
          name.contains('\r') ||
          name.contains('\n') ||
          name.contains('\x00')) {
        throw MailValidationException('Invalid header name: "$name".');
      }
      if (value.contains('\r') ||
          value.contains('\n') ||
          value.contains('\x00')) {
        throw MailValidationException(
          'Header "$name" cannot contain control line breaks.',
        );
      }
      if (reserved.contains(name.toLowerCase())) {
        throw MailValidationException(
          'Header "$name" is managed by Lycaste and cannot be overridden.',
        );
      }
    }
  }

  /// Creates a copy of this message.
  MailMessage copy() {
    return MailMessage(
      from: from,
      to: List<MailAddress>.from(to),
      cc: List<MailAddress>.from(cc),
      bcc: List<MailAddress>.from(bcc),
      replyTo: List<MailAddress>.from(replyTo),
      subject: subject,
      html: html,
      text: text,
      headers: Map<String, String>.from(headers),
      attachments: List<Attachment>.from(attachments),
      priority: priority,
    );
  }
}
