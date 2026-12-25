import 'dart:io';
import 'dart:typed_data';

import 'package:mime/mime.dart' as mime;
import 'package:path/path.dart' as p;

import '../exceptions/mail_exceptions.dart';

/// How an attachment should be included in the message.
enum AttachmentDisposition {
  attachment,
  inline,
}

/// Represents a file or in-memory content attached to an email.
class Attachment {
  final String? filePath;
  final Uint8List? bytes;
  final String filename;
  final String? contentType;
  final AttachmentDisposition disposition;
  final String? contentId;

  Attachment._({
    required this.filename,
    this.filePath,
    this.bytes,
    this.contentType,
    this.disposition = AttachmentDisposition.attachment,
    this.contentId,
  });

  /// Creates an attachment from a local file path.
  factory Attachment.file(
    String filePath, {
    String? filename,
    String? contentType,
    AttachmentDisposition disposition = AttachmentDisposition.attachment,
    String? contentId,
  }) {
    final name = filename ?? p.basename(filePath);
    if (name.trim().isEmpty) {
      throw const MailAttachmentException(
          'Attachment filename cannot be empty.');
    }
    return Attachment._(
      filePath: filePath,
      filename: name,
      contentType: contentType,
      disposition: disposition,
      contentId: contentId,
    );
  }

  /// Creates an attachment from in-memory bytes.
  factory Attachment.bytes(
    List<int> bytes, {
    required String filename,
    String? contentType,
    AttachmentDisposition disposition = AttachmentDisposition.attachment,
    String? contentId,
  }) {
    if (filename.trim().isEmpty) {
      throw const MailAttachmentException(
          'Attachment filename cannot be empty.');
    }
    return Attachment._(
      bytes: Uint8List.fromList(bytes),
      filename: filename,
      contentType: contentType,
      disposition: disposition,
      contentId: contentId,
    );
  }

  /// Creates an inline image attachment that can be referenced via `cid:`.
  ///
  /// The [contentId] is the CID used in the HTML, for example:
  /// `<img src="cid:logo">`.
  factory Attachment.inlineFile(
    String filePath, {
    required String contentId,
    String? filename,
    String? contentType,
  }) {
    return Attachment.file(
      filePath,
      filename: filename,
      contentType: contentType,
      disposition: AttachmentDisposition.inline,
      contentId: contentId,
    );
  }

  /// Creates an inline image attachment from bytes.
  factory Attachment.inlineBytes(
    List<int> bytes, {
    required String filename,
    required String contentId,
    String? contentType,
  }) {
    return Attachment.bytes(
      bytes,
      filename: filename,
      contentType: contentType,
      disposition: AttachmentDisposition.inline,
      contentId: contentId,
    );
  }

  bool get isInline => disposition == AttachmentDisposition.inline;

  /// Resolves the MIME type from explicit value, filename, or bytes.
  String resolveContentType() {
    if (contentType != null && contentType!.trim().isNotEmpty) {
      return contentType!.trim();
    }
    final headerBytes = bytes != null && bytes!.length >= 12
        ? bytes!.sublist(0, bytes!.length > 12 ? 12 : bytes!.length)
        : null;
    final detected = mime.lookupMimeType(
      filename,
      headerBytes: headerBytes,
    );
    return detected ?? 'application/octet-stream';
  }

  /// Loads the attachment bytes, reading from disk when needed.
  Future<Uint8List> readBytes() async {
    final inMemory = bytes;
    if (inMemory != null) return inMemory;

    final path = filePath;
    if (path == null) {
      throw const MailAttachmentException(
          'Attachment has no file path or bytes.');
    }

    final file = File(path);
    try {
      final data = await file.readAsBytes();
      _validateSize(data.length, source: path);
      return data;
    } on MailAttachmentException {
      rethrow;
    } on FileSystemException catch (e, st) {
      if (!await file.exists()) {
        throw MailAttachmentException('Attachment file not found: $path');
      }
      throw MailAttachmentException(
        'Could not read attachment file: $path',
        cause: e,
        stackTrace: st,
      );
    } catch (e, st) {
      throw MailAttachmentException(
        'Could not read attachment file: $path',
        cause: e,
        stackTrace: st,
      );
    }
  }

  /// Validates the attachment before sending.
  Future<void> validate({int maxBytes = 20 * 1024 * 1024}) async {
    if (filename.trim().isEmpty) {
      throw const MailAttachmentException(
          'Attachment filename cannot be empty.');
    }
    _rejectHeaderInjection(filename, field: 'attachment filename');
    if (contentType != null) {
      _rejectHeaderInjection(contentType!, field: 'attachment contentType');
      if (contentType!.trim().isEmpty) {
        throw const MailAttachmentException(
          'Attachment contentType cannot be empty when provided.',
        );
      }
    }
    if (contentId != null) {
      _rejectHeaderInjection(contentId!, field: 'attachment contentId');
      if (contentId!.trim().isEmpty) {
        throw const MailAttachmentException(
            'Attachment contentId cannot be empty.');
      }
    }
    if (isInline && (contentId == null || contentId!.trim().isEmpty)) {
      throw const MailAttachmentException(
        'Inline attachments require a non-empty contentId.',
      );
    }

    final inMemory = bytes;
    if (inMemory != null) {
      _validateSize(inMemory.length, source: filename, maxBytes: maxBytes);
      return;
    }

    final path = filePath;
    if (path == null) {
      throw MailAttachmentException(
        'Attachment "$filename" has no file path or bytes.',
      );
    }
    final file = File(path);
    try {
      final length = await file.length();
      _validateSize(length, source: path, maxBytes: maxBytes);
    } on MailAttachmentException {
      rethrow;
    } on FileSystemException {
      if (!await file.exists()) {
        throw MailAttachmentException('Attachment file not found: $path');
      }
      rethrow;
    }
  }

  static void _validateSize(
    int length, {
    required String source,
    int maxBytes = 20 * 1024 * 1024,
  }) {
    if (length < 0) {
      throw MailAttachmentException('Invalid attachment size for $source.');
    }
    if (length > maxBytes) {
      final mb = (maxBytes / (1024 * 1024)).toStringAsFixed(0);
      throw MailAttachmentException(
        'Attachment "$source" exceeds the maximum allowed size of $mb MB.',
      );
    }
  }

  static void _rejectHeaderInjection(String value, {required String field}) {
    if (value.contains('\r') ||
        value.contains('\n') ||
        value.contains('\x00')) {
      throw MailAttachmentException(
        'Invalid $field: control characters are not allowed.',
      );
    }
  }
}
