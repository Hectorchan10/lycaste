import 'dart:io';

import 'package:lycaste/lycaste.dart';

class WelcomeMail extends Mailable {
  WelcomeMail({required this.name});
  final String name;

  @override
  Envelope envelope() => Envelope(subject: 'Bienvenido a Lycaste');

  @override
  Content content() => Content(
        view: MailView.file(
          htmlPath: 'example/templates/welcome.html',
          data: {'name': name, 'app': 'Lycaste'},
        ),
        text: 'Hola $name, bienvenido a Lycaste.',
      );
}

Future<void> main(List<String> args) async {
  final to = _argValue(args, '--to') ?? 'demo@example.com';
  final useRaw = args.contains('--raw');
  final htmlPath = _argValue(args, '--html');

  Mail.configureSmtp(
    host: 'localhost',
    port: 1025,
    from: 'no-reply@example.com',
    allowInsecure: true,
  );

  if (useRaw) {
    await Mail.send(
      to: to,
      subject: 'Prueba Lycaste',
      html: '<h1>Hola</h1><p>Mensaje enviado con Lycaste.</p>',
      text: 'Hola. Mensaje enviado con Lycaste.',
    );
  } else if (htmlPath != null) {
    await Mail.send(
      to: to,
      subject: 'Prueba Lycaste',
      html: await _readFile(htmlPath),
      text: 'Mensaje enviado con Lycaste.',
    );
  } else {
    await Mail.to(to).send(WelcomeMail(name: 'Daniel'));
  }

  print('Correo enviado a $to');
  await Mail.close();
}

String? _argValue(List<String> args, String name) {
  final index = args.indexOf(name);
  if (index == -1 || index + 1 >= args.length) return null;
  return args[index + 1];
}

Future<String> _readFile(String path) async {
  // Simple local helper for the example.
  return File(path).readAsString();
}
