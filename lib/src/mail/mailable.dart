import '../attachments/attachment.dart';
import '../templates/template_renderer.dart';
import 'content.dart';
import 'envelope.dart';
import 'mail_message.dart';

/// Base class for reusable, typed email definitions.
///
/// Extend this class and implement [envelope] and [content].
abstract class Mailable {
  const Mailable();

  /// Defines subject/sender/recipients metadata.
  Envelope envelope() => Envelope();

  /// Defines the message body.
  Content content() => const Content();

  /// Attachments to include.
  List<Attachment> attachments() => const <Attachment>[];

  /// Custom headers to include.
  Map<String, String> headers() => const <String, String>{};

  /// Builds a normalized [MailMessage] from this mailable.
  Future<MailMessage> buildMessage({
    TemplateRenderer renderer = const TemplateRenderer(),
  }) async {
    final env = envelope();
    final body = content();

    String? html = body.html;
    String? text = body.text;

    if (body.view != null) {
      final rendered = await renderer.render(body.view!);
      html = html ?? rendered.html;
      text = text ?? rendered.text;
    }

    final message = MailMessage(
      from: env.from,
      to: List.of(env.to),
      cc: List.of(env.cc),
      bcc: List.of(env.bcc),
      replyTo: List.of(env.replyTo),
      subject: env.subject,
      html: html,
      text: text,
      headers: <String, String>{...headers()},
      attachments: List.of(attachments()),
      priority: env.priority ?? MailPriority.normal,
    );

    return message;
  }
}
