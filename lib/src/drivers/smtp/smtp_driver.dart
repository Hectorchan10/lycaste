import 'dart:async';
import 'dart:io';

import 'package:mailer/mailer.dart' as mailer;
import 'package:mailer/smtp_server.dart' as mailer_smtp;

import '../../attachments/attachment.dart';
import '../../exceptions/mail_exceptions.dart';
import '../../mail/mail_message.dart';
import '../mail_driver.dart';
import 'smtp_config.dart';

/// SMTP driver backed by the `mailer` package.
///
/// This is the only layer that depends on `package:mailer`.
class SmtpMailerDriver implements MailDriver {
  final SmtpConfig config;
  final mailer_smtp.SmtpServer _server;

  SmtpMailerDriver(this.config) : _server = _buildServer(config);

  @override
  String get name => config.name ?? 'smtp';

  static mailer_smtp.SmtpServer _buildServer(SmtpConfig config) {
    return mailer_smtp.SmtpServer(
      config.host,
      port: config.port,
      username: config.username,
      password: config.password,
      ssl: config.ssl,
      allowInsecure: config.allowInsecure,
      ignoreBadCertificate: config.ignoreBadCertificate,
    );
  }

  @override
  Future<SendResult> send(MailMessage message) async {
    await message.validate();

    final mailerMessage = await toMailerMessage(message);

    try {
      final report = await mailer
          .send(mailerMessage, _server, timeout: config.timeout)
          .timeout(config.timeout, onTimeout: () {
        throw MailTransportException(
          'SMTP send timed out after ${config.timeout.inSeconds} seconds.',
        );
      });

      return SendResult(
        success: true,
        driver: name,
        metadata: {
          'connectionOpened': report.connectionOpened,
          'messageSendingStart': report.messageSendingStart.toIso8601String(),
          'messageSendingEnd': report.messageSendingEnd.toIso8601String(),
        },
      );
    } on MailTransportException {
      rethrow;
    } on mailer.MailerException catch (e) {
      final details = e.problems.map((p) => '${p.code}: ${p.msg}').join('; ');
      throw MailTransportException(
        'SMTP transport failed: $details',
        cause: e,
      );
    } on TimeoutException catch (e) {
      throw MailTransportException(
        'SMTP send timed out after ${config.timeout.inSeconds} seconds.',
        cause: e,
      );
    } catch (e, st) {
      throw MailTransportException(
        'Unexpected SMTP transport error: ${e.runtimeType}.',
        cause: e,
        stackTrace: st,
      );
    }
  }

  /// Converts a [MailMessage] to a `package:mailer` [mailer.Message].
  Future<mailer.Message> toMailerMessage(MailMessage message) async {
    final mailerMessage = mailer.Message();

    if (message.from != null) {
      mailerMessage.from = mailer.Address(
        message.from!.address,
        message.from!.name,
      );
    }

    mailerMessage.recipients = message.to
        .map((a) => mailer.Address(a.address, a.name))
        .toList(growable: false);
    mailerMessage.ccRecipients = message.cc
        .map((a) => mailer.Address(a.address, a.name))
        .toList(growable: false);
    mailerMessage.bccRecipients = message.bcc
        .map((a) => mailer.Address(a.address, a.name))
        .toList(growable: false);

    if (message.replyTo.isNotEmpty) {
      mailerMessage.headers['Reply-To'] =
          message.replyTo.map((a) => a.formatted).join(', ');
    }

    mailerMessage.subject = message.subject ?? '';
    mailerMessage.text = message.text;
    mailerMessage.html = message.html;

    message.headers.forEach((key, value) {
      mailerMessage.headers[key] = value;
    });

    if (message.priority != MailPriority.normal) {
      mailerMessage.headers['X-Priority'] = message.priority.value.toString();
      mailerMessage.headers['Importance'] = _importance(message.priority);
    }

    for (final attachment in message.attachments) {
      mailerMessage.attachments.add(await _toMailerAttachment(attachment));
    }

    return mailerMessage;
  }

  Future<mailer.Attachment> _toMailerAttachment(Attachment attachment) async {
    final mailer.Attachment result;
    final bytes = attachment.bytes;

    if (bytes != null) {
      result = mailer.StreamAttachment(
        Stream<List<int>>.value(bytes),
        attachment.resolveContentType(),
        fileName: attachment.filename,
      );
    } else if (attachment.filePath != null) {
      result = mailer.FileAttachment(
        File(attachment.filePath!),
        fileName: attachment.filename,
        contentType: attachment.contentType,
      );
    } else {
      throw MailAttachmentException(
        'Attachment "${attachment.filename}" has no content.',
      );
    }

    if (attachment.isInline) {
      result.location = mailer.Location.inline;
      result.cid = _normalizeCid(attachment.contentId!);
    }

    return result;
  }

  static String _normalizeCid(String cid) {
    final trimmed = cid.trim();
    if (trimmed.startsWith('<') && trimmed.endsWith('>')) return trimmed;
    return '<$trimmed>';
  }

  static String _importance(MailPriority priority) {
    switch (priority) {
      case MailPriority.highest:
      case MailPriority.high:
        return 'high';
      case MailPriority.normal:
        return 'normal';
      case MailPriority.low:
      case MailPriority.lowest:
        return 'low';
    }
  }

  @override
  Future<void> close() async {
    // mailer.SmtpServer does not hold a persistent connection by itself;
    // connections are per-send unless PersistentConnection is used.
  }
}

/// Convenience alias matching the name used in documentation examples.
class SmtpDriver extends SmtpMailerDriver {
  SmtpDriver(super.config);

  factory SmtpDriver.host({
    required String host,
    int port = 587,
    String? username,
    String? password,
    bool ssl = false,
    bool allowInsecure = false,
    bool ignoreBadCertificate = false,
    String? name,
    Duration timeout = const Duration(seconds: 30),
  }) {
    return SmtpDriver(
      SmtpConfig(
        host: host,
        port: port,
        username: username,
        password: password,
        ssl: ssl,
        allowInsecure: allowInsecure,
        ignoreBadCertificate: ignoreBadCertificate,
        name: name,
        timeout: timeout,
      ),
    );
  }
}
