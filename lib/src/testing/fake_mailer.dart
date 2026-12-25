import 'dart:collection';

import '../attachments/attachment.dart';
import '../drivers/mail_driver.dart';
import '../exceptions/mail_exceptions.dart';
import '../mail/mail_message.dart';
import '../support/address.dart';

/// A recorded sent message.
class SentMessage {
  final MailMessage message;
  final String connection;
  final SendResult result;

  SentMessage({
    required this.message,
    required this.connection,
    required this.result,
  });

  MailAddressList get to => MailAddressList(message.to);
  MailAddressList get cc => MailAddressList(message.cc);
  MailAddressList get bcc => MailAddressList(message.bcc);
  String? get subject => message.subject;
  String? get html => message.html;
  String? get text => message.text;
  MailAddress? get from => message.from;
  List<Attachment> get attachments => message.attachments;
  Map<String, String> get headers => message.headers;

  bool hasTo(String address) => to.containsAddress(address);
  bool hasCc(String address) => cc.containsAddress(address);
  bool hasBcc(String address) => bcc.containsAddress(address);
}

/// A list of addresses that also matches plain email strings in [contains].
class MailAddressList extends ListBase<MailAddress> {
  final List<MailAddress> _inner;

  MailAddressList(List<MailAddress> inner)
      : _inner = List<MailAddress>.from(inner);

  @override
  int get length => _inner.length;

  @override
  set length(int value) => _inner.length = value;

  @override
  MailAddress operator [](int index) => _inner[index];

  @override
  void operator []=(int index, MailAddress value) => _inner[index] = value;

  @override
  bool contains(Object? element) {
    if (element is String) return containsAddress(element);
    if (element is MailAddress) {
      return _inner
          .any((a) => a.address.toLowerCase() == element.address.toLowerCase());
    }
    return super.contains(element);
  }

  bool containsAddress(String address) {
    final needle = address.toLowerCase();
    return _inner.any((a) => a.address.toLowerCase() == needle);
  }
}

/// In-memory driver used for tests.
class ArrayMailDriver implements MailDriver {
  final List<SentMessage> _sent = <SentMessage>[];
  final String _name;
  Object? _nextError;
  Object? _persistentError;
  int sendCount = 0;

  ArrayMailDriver({String name = 'array'}) : _name = name;

  @override
  String get name => _name;

  List<SentMessage> get sent => List.unmodifiable(_sent);

  /// Makes the next send fail with [error]. If [error] is not an Exception,
  /// it will be wrapped in [MailTransportException].
  void failNext([Object? error]) {
    _nextError =
        error ?? const MailTransportException('Simulated mail failure.');
  }

  /// Makes all subsequent sends fail until [clearFailure] is called.
  void failAlways([Object? error]) {
    _persistentError =
        error ?? const MailTransportException('Simulated mail failure.');
  }

  void clearFailure() {
    _nextError = null;
    _persistentError = null;
  }

  void reset() {
    _sent.clear();
    _nextError = null;
    _persistentError = null;
    sendCount = 0;
  }

  @override
  Future<void> close() async {}

  @override
  Future<SendResult> send(MailMessage message) async {
    await message.validate();
    sendCount++;

    final error = _nextError ?? _persistentError;
    _nextError = null;
    if (error != null) {
      if (error is Exception) throw error;
      throw MailTransportException('Simulated mail failure.', cause: error);
    }

    final result = SendResult(
      success: true,
      driver: name,
      messageId: 'fake-${DateTime.now().microsecondsSinceEpoch}-$sendCount',
    );
    final record = SentMessage(
      message: message.copy(),
      connection: name,
      result: result,
    );
    _sent.add(record);
    return result;
  }
}
