---
name: lycaste
description: Use Lycaste to send emails from Dart server apps. Covers setup, mailables, templates, attachments, testing, and custom drivers.
---

# Lycaste

Use this skill when working with the `lycaste` Dart package for sending emails.

## Setup

```dart
import 'package:lycaste/lycaste.dart';

Mail.configureSmtp(
  host: 'smtp.example.com',
  port: 587,
  username: 'user@example.com',
  password: 'secret',
  from: 'no-reply@example.com',
);
```

For named connections:

```dart
Mail.configure({
  'default': 'smtp',
  'mailers': {
    'smtp': SmtpDriver.host(host: 'smtp.example.com', port: 587, username: 'user', password: 'pass'),
  },
  'from': 'no-reply@example.com',
});
```

## Send

```dart
// Raw
await Mail.send(
  to: 'user@example.com',
  subject: 'Hello',
  html: '<p>Hello</p>',
  text: 'Hello',
);

// Fluent
await Mail.to('user@example.com')
    .cc('cc@example.com')
    .bcc('hidden@example.com')
    .subject('Hello')
    .send(WelcomeMail(name: 'Daniel'));

// Explicit connection
await Mail.connection('smtp').to('user@example.com').send(WelcomeMail(name: 'Daniel'));
```

`to/cc/bcc/replyTo` accept `String`, `MailAddress`, or an `Iterable`.

## Mailable

```dart
class WelcomeMail extends Mailable {
  WelcomeMail({required this.name});
  final String name;

  @override
  Envelope envelope() => Envelope(
        subject: 'Welcome',
        from: MailAddress('no-reply@example.com', 'App'),
      );

  @override
  Content content() => Content(
        html: '<h1>Hello $name</h1>',
        text: 'Hello $name',
      );

  @override
  List<Attachment> attachments() => const [];
}
```

## Templates (Mustache)

```dart
Content(
  view: MailView(
    html: '<h1>Hello {{ name }}</h1>',
    text: 'Hello {{ name }}',
    data: {'name': 'Daniel'},
  ),
);

// File templates
Content(
  view: MailView.file(
    htmlPath: 'templates/welcome.html',
    textPath: 'templates/welcome.txt',
    data: {'name': 'Daniel'},
  ),
);
```

Rules:
- `{{ name }}` escapes HTML.
- `{{{ name }}}` inserts raw HTML.
- Missing variables throw.
- Layouts use `{{{ content }}}` for the rendered body.

## Attachments

```dart
Attachment.file('invoice.pdf', filename: 'invoice.pdf');
Attachment.bytes(bytes, filename: 'report.csv', contentType: 'text/csv');

// Inline image (CID)
final logo = Attachment.inlineBytes(imageBytes, filename: 'logo.png', contentId: 'logo');
// HTML: <img src="cid:logo" />

// Fluent
await Mail.to('user@example.com')
    .attachFile('invoice.pdf')
    .attachBytes(bytes, filename: 'report.csv')
    .sendMessage(subject: 'Files', text: 'See attachments');
```

## Testing

```dart
import 'package:lycaste/lycaste.dart';
import 'package:test/test.dart';

test('sends welcome mail', () async {
  Mail.fake();

  await Mail.to('test@example.com').send(WelcomeMail(name: 'Daniel'));

  final sent = Mail.sent();
  expect(sent, hasLength(1));
  expect(sent.single.hasTo('test@example.com'), isTrue);
  expect(sent.single.subject, contains('Welcome'));
});

Mail.fake().failNext(MailTransportException('boom')); // simulate failure
```

## Notes / pitfalls

- SMTP driver uses `dart:io` (server only, not web).
- Never put SMTP credentials in Flutter/client apps; send via backend.
- A timeout does not guarantee the message was not delivered.
- `Mail.configureSmtp()` / `Mail.configure()` set global config; use `Mail.reset()` in tests.
- For custom transports, implement `MailDriver` (`name`, `send`, `close`).
