import 'dart:collection';
import 'dart:io';

import 'package:mustache_template/mustache_template.dart';

import '../exceptions/mail_exceptions.dart';
import 'mail_view.dart';

/// Renders [MailView] templates using `package:mustache_template`.
///
/// Supported syntax:
/// - `{{ name }}`: HTML-escaped value (safe for HTML output).
/// - `{{{ name }}}`: raw value (no escaping).
///
/// Missing variables throw a [MailException] (strict mode).
/// Values are never re-interpolated, even if they contain mustache tags.
class TemplateRenderer {
  static const int _maxCacheEntries = 128;
  static final LinkedHashMap<String, Template> _templateCache =
      LinkedHashMap<String, Template>();

  const TemplateRenderer();

  Future<RenderedContent> render(MailView view) async {
    final htmlTemplate = await _resolveSource(
      source: view.html,
      isFile: view.htmlIsFile,
      label: 'HTML template',
    );
    final textTemplate = await _resolveSource(
      source: view.text,
      isFile: view.textIsFile,
      label: 'Text template',
    );

    String? html = htmlTemplate == null
        ? null
        : _renderTemplate(
            htmlTemplate,
            view.data,
            escapeHtml: true,
            label: 'HTML template',
          );
    String? text = textTemplate == null
        ? null
        : _renderTemplate(
            textTemplate,
            view.data,
            escapeHtml: false,
            label: 'Text template',
          );

    if (html != null && view.layoutHtml != null) {
      final layout = await _resolveSource(
        source: view.layoutHtml,
        isFile: view.layoutHtmlIsFile,
        label: 'HTML layout',
      );
      if (layout != null) {
        final layoutData = <String, Object?>{
          ...view.data,
          'content': html,
        };
        html = _renderTemplate(
          layout,
          layoutData,
          escapeHtml: true,
          label: 'HTML layout',
        );
      }
    }

    if (text != null && view.layoutText != null) {
      final layout = await _resolveSource(
        source: view.layoutText,
        isFile: view.layoutTextIsFile,
        label: 'Text layout',
      );
      if (layout != null) {
        final layoutData = <String, Object?>{
          ...view.data,
          'content': text,
        };
        text = _renderTemplate(
          layout,
          layoutData,
          escapeHtml: false,
          label: 'Text layout',
        );
      }
    }

    return RenderedContent(html: html, text: text);
  }

  Future<String?> _resolveSource({
    required String? source,
    required bool? isFile,
    required String label,
  }) async {
    if (source == null) return null;

    final shouldLoadFile = isFile ?? false;
    if (!shouldLoadFile) return source;

    final file = File(source);
    try {
      return await file.readAsString();
    } on FileSystemException catch (e, st) {
      if (!await file.exists()) {
        throw MailConfigurationException('$label file not found: $source');
      }
      throw MailConfigurationException(
        'Could not read $label file: $source',
        cause: e,
        stackTrace: st,
      );
    } catch (e, st) {
      throw MailConfigurationException(
        'Could not read $label file: $source',
        cause: e,
        stackTrace: st,
      );
    }
  }

  String _renderTemplate(
    String source,
    Map<String, Object?> data, {
    required bool escapeHtml,
    required String label,
  }) {
    try {
      final template =
          _compileTemplate(source, escapeHtml: escapeHtml, label: label);
      return template.renderString(data);
    } on TemplateException catch (e) {
      throw MailConfigurationException(
        'Failed to render $label: ${e.message}',
        cause: e,
      );
    }
  }

  static Template _compileTemplate(
    String source, {
    required bool escapeHtml,
    required String label,
  }) {
    final key = '${escapeHtml ? 'h' : 't'}\u0000$label\u0000$source';
    final cached = _templateCache.remove(key);
    if (cached != null) {
      _templateCache[key] = cached; // mark as most recently used
      return cached;
    }

    final template = Template(
      source,
      htmlEscapeValues: escapeHtml,
      lenient: false,
      name: label,
    );

    _templateCache[key] = template;
    if (_templateCache.length > _maxCacheEntries) {
      _templateCache.remove(_templateCache.keys.first);
    }
    return template;
  }
}

/// Rendered HTML/text output.
class RenderedContent {
  final String? html;
  final String? text;

  const RenderedContent({this.html, this.text});
}
