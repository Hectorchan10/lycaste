import '../templates/mail_view.dart';

/// The body content of a mailable.
class Content {
  /// Inline HTML content.
  final String? html;

  /// Inline plain-text content.
  final String? text;

  /// A template view to render (HTML and/or text).
  final MailView? view;

  const Content({
    this.html,
    this.text,
    this.view,
  });
}
