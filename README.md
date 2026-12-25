# Lycaste

Simple, modular email library for Dart server apps.

## Features

- Fluent API: `Mail.to(...).send(...)`
- Raw sends: `Mail.send(...)`
- Mailables (`Envelope` + `Content`)
- HTML/text content and Mustache templates
- File/bytes/inline (CID) attachments
- SMTP driver + failover + fake driver for tests

## Install

```yaml
dependencies:
  lycaste: ^0.1.0
```

```dart
import 'package:lycaste/lycaste.dart';
```

## Setup

```dart
Mail.configureSmtp(
  host: 'smtp.example.com',
  port: 587,
  username: 'user@example.com',
  password: 'secret',
  from: 'no-reply@example.com',
);
```

## Send

```dart
await Mail.send(
  to: 'user@example.com',
  subject: 'Hello',
  html: '<h1>Hello</h1>',
  text: 'Hello',
);

await Mail.to('user@example.com')
    .cc('cc@example.com')
    .send(WelcomeMail(name: 'Daniel'));
```

## Mailable

```dart
class WelcomeMail extends Mailable {
  WelcomeMail({required this.name});
  final String name;

  @override
  Envelope envelope() => Envelope(subject: 'Welcome');

  @override
  Content content() => Content(
        html: '<h1>Hello $name</h1>',
        text: 'Hello $name',
      );
}
```

## Templates

```dart
Content(
  view: MailView(
    html: '<h1>Hello {{ name }}</h1>',
    data: {'name': 'Daniel'},
  ),
);

// From files
Content(
  view: MailView.file(
    htmlPath: 'templates/welcome.html',
    data: {'name': 'Daniel'},
  ),
);
```

Use `{{ name }}` for escaped HTML and `{{{ content }}}` for raw HTML (layouts).

## Attachments

```dart
Attachment.file('invoice.pdf');
Attachment.bytes(bytes, filename: 'report.csv');

// Inline image
Attachment.inlineBytes(imageBytes, filename: 'logo.png', contentId: 'logo');
// <img src="cid:logo" />
```

## Testing

```dart
Mail.fake();

await Mail.to('test@example.com').send(WelcomeMail(name: 'Daniel'));

expect(Mail.sent(), hasLength(1));
```

## Notes

- SMTP uses `dart:io` (not supported on web).
- Do not put SMTP credentials in Flutter/client apps.
- A timeout does not guarantee the message was not delivered.
