/// Describes a template to render as email content.
///
/// [html] and [text] are treated as inline template strings by default.
/// To load a template from disk, use [MailView.file] or set
/// [htmlIsFile] / [textIsFile] to `true` explicitly.
///
/// Layouts: when using [layoutHtml] / [layoutText], inject the rendered body
/// with `{{{ content }}}` (raw) so the content is not HTML-escaped again.
class MailView {
  final String? html;
  final String? text;
  final Map<String, Object?> data;
  final bool? htmlIsFile;
  final bool? textIsFile;

  /// Optional layout/wrapper template. The rendered content is injected into
  /// the layout as the `content` variable.
  final String? layoutHtml;
  final String? layoutText;
  final bool? layoutHtmlIsFile;
  final bool? layoutTextIsFile;

  const MailView({
    this.html,
    this.text,
    this.data = const <String, Object?>{},
    this.htmlIsFile,
    this.textIsFile,
    this.layoutHtml,
    this.layoutText,
    this.layoutHtmlIsFile,
    this.layoutTextIsFile,
  });

  /// Loads HTML/text templates from file paths.
  ///
  /// This is equivalent to setting `htmlIsFile`/`textIsFile` to `true`.
  const MailView.file({
    String? htmlPath,
    String? textPath,
    this.data = const <String, Object?>{},
    String? layoutHtmlPath,
    String? layoutTextPath,
    bool layoutHtmlIsFile = true,
    bool layoutTextIsFile = true,
  })  : html = htmlPath,
        text = textPath,
        htmlIsFile = htmlPath == null ? null : true,
        textIsFile = textPath == null ? null : true,
        layoutHtml = layoutHtmlPath,
        layoutText = layoutTextPath,
        layoutHtmlIsFile = layoutHtmlPath == null ? null : layoutHtmlIsFile,
        layoutTextIsFile = layoutTextPath == null ? null : layoutTextIsFile;
}
