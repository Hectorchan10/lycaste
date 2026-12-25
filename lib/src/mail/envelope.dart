import '../support/address.dart';
import 'mail_message.dart';

/// Metadata for a mailable: subject, sender, recipients, reply-to, priority.
class Envelope {
  final String? subject;
  final MailAddress? from;
  final List<MailAddress> to;
  final List<MailAddress> cc;
  final List<MailAddress> bcc;
  final List<MailAddress> replyTo;
  final MailPriority? priority;

  Envelope({
    this.subject,
    Object? from,
    List<Object>? to,
    List<Object>? cc,
    List<Object>? bcc,
    List<Object>? replyTo,
    this.priority,
  })  : from = from == null ? null : MailAddress.parse(from),
        to = _normalizeAddresses(to),
        cc = _normalizeAddresses(cc),
        bcc = _normalizeAddresses(bcc),
        replyTo = _normalizeAddresses(replyTo);

  static List<MailAddress> _normalizeAddresses(List<Object>? values) {
    if (values == null) return const <MailAddress>[];
    return values.map(MailAddress.parse).toList(growable: false);
  }
}
