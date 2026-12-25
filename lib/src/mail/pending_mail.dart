import '../attachments/attachment.dart';
import '../drivers/mail_driver.dart';
import '../support/address.dart';
import 'mail_message.dart';
import 'mailable.dart';
import 'mailer_manager.dart';

/// Fluent builder for composing and sending messages.
class PendingMail {
  final MailerManager _manager;
  final List<MailAddress> _to = <MailAddress>[];
  final List<MailAddress> _cc = <MailAddress>[];
  final List<MailAddress> _bcc = <MailAddress>[];
  final List<MailAddress> _replyTo = <MailAddress>[];
  final Map<String, String> _headers = <String, String>{};
  final List<Attachment> _attachments = <Attachment>[];
  MailAddress? _from;
  MailPriority? _priority;
  String? _subject;
  String? _connection;

  PendingMail(this._manager);

  PendingMail to(Object value) {
    _to.addAll(_normalizeRecipients(value));
    return this;
  }

  PendingMail cc(Object value) {
    _cc.addAll(_normalizeRecipients(value));
    return this;
  }

  PendingMail bcc(Object value) {
    _bcc.addAll(_normalizeRecipients(value));
    return this;
  }

  PendingMail replyTo(Object value) {
    _replyTo.addAll(_normalizeRecipients(value));
    return this;
  }

  PendingMail from(Object value) {
    _from = MailAddress.parse(value);
    return this;
  }

  PendingMail subject(String value) {
    _subject = value;
    return this;
  }

  PendingMail header(String name, String value) {
    _headers[name] = value;
    return this;
  }

  PendingMail headers(Map<String, String> values) {
    _headers.addAll(values);
    return this;
  }

  PendingMail priority(MailPriority value) {
    _priority = value;
    return this;
  }

  PendingMail attach(Attachment attachment) {
    _attachments.add(attachment);
    return this;
  }

  PendingMail attachMany(Iterable<Attachment> attachments) {
    _attachments.addAll(attachments);
    return this;
  }

  /// Attaches a local file.
  PendingMail attachFile(
    String path, {
    String? filename,
    String? contentType,
  }) {
    return attach(
      Attachment.file(path, filename: filename, contentType: contentType),
    );
  }

  /// Attaches in-memory bytes.
  PendingMail attachBytes(
    List<int> bytes, {
    required String filename,
    String? contentType,
  }) {
    return attach(
      Attachment.bytes(bytes, filename: filename, contentType: contentType),
    );
  }

  /// Attaches an inline file (CID), useful for images in HTML.
  PendingMail attachInlineFile(
    String path, {
    required String contentId,
    String? filename,
    String? contentType,
  }) {
    return attach(
      Attachment.inlineFile(
        path,
        contentId: contentId,
        filename: filename,
        contentType: contentType,
      ),
    );
  }

  /// Selects the connection/mailer to use.
  PendingMail connection(String name) {
    _connection = name;
    return this;
  }

  /// Sends a [Mailable].
  Future<SendResult> send(Mailable mailable) async {
    final message = await _buildFromMailable(mailable);
    return _manager.sendMessage(message, connection: _connection);
  }

  /// Sends a raw message without a [Mailable].
  Future<SendResult> sendMessage({
    String? subject,
    String? html,
    String? text,
  }) {
    final message = MailMessage(
      from: _from,
      to: List<MailAddress>.from(_to),
      cc: List<MailAddress>.from(_cc),
      bcc: List<MailAddress>.from(_bcc),
      replyTo: List<MailAddress>.from(_replyTo),
      subject: subject ?? _subject,
      html: html,
      text: text,
      headers: Map<String, String>.from(_headers),
      attachments: List<Attachment>.from(_attachments),
      priority: _priority ?? MailPriority.normal,
    );
    return _manager.sendMessage(message, connection: _connection);
  }

  Future<MailMessage> _buildFromMailable(Mailable mailable) async {
    final message = await mailable.buildMessage(renderer: _manager.renderer);
    if (_to.isNotEmpty) message.to.addAll(_to);
    if (_cc.isNotEmpty) message.cc.addAll(_cc);
    if (_bcc.isNotEmpty) message.bcc.addAll(_bcc);
    if (_replyTo.isNotEmpty) message.replyTo.addAll(_replyTo);
    if (_from != null) message.from = _from;
    if (_headers.isNotEmpty) message.headers.addAll(_headers);
    if (_attachments.isNotEmpty) message.attachments.addAll(_attachments);
    if (_priority != null) message.priority = _priority!;
    if (_subject != null) message.subject = _subject;
    return message;
  }

  static List<MailAddress> _normalizeRecipients(Object value) {
    if (value is MailAddress) return <MailAddress>[value];
    if (value is String) return <MailAddress>[MailAddress.parse(value)];
    if (value is Iterable) {
      return value
          .map((item) => MailAddress.parse(item as Object))
          .toList(growable: false);
    }
    throw ArgumentError(
      'Recipients must be a String, MailAddress, or Iterable, got: ${value.runtimeType}.',
    );
  }
}
