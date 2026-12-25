import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wachbuch_mobile/security/chat_biometrics.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const prompt = ChatBiometricPrompt(title: 'Chat entsperren', cancel: 'Abbrechen');
  const biometrics = ChatBiometrics();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  tearDown(() => messenger.setMockMethodCallHandler(ChatBiometrics.channel, null));

  test('speichert und liest den Schlüssel mit den Texten der Abfrage', () async {
    String? secret;
    messenger.setMockMethodCallHandler(ChatBiometrics.channel, (call) async {
      if (call.method == 'enabled') return secret != null;
      if (call.method == 'clear') return secret = null;
      expect((call.arguments as Map)['title'], 'Chat entsperren');
      expect((call.arguments as Map)['cancel'], 'Abbrechen');
      if (call.method == 'save') {
        secret = (call.arguments as Map)['secret'] as String;
        return null;
      }
      return secret;
    });
    expect(await biometrics.enabled(), isFalse);
    await biometrics.save({'d': 'geheim'}, prompt);
    expect(await biometrics.enabled(), isTrue);
    expect(await biometrics.read(prompt), {'d': 'geheim'});
    await biometrics.clear();
    expect(await biometrics.enabled(), isFalse);
  });

  test('übersetzt die Fehler der nativen Seite', () async {
    for (final (code, problem) in [
      ('cancelled', ChatBiometricProblem.cancelled),
      ('lockedOut', ChatBiometricProblem.lockedOut),
      ('invalidated', ChatBiometricProblem.invalidated),
      ('unavailable', ChatBiometricProblem.unavailable),
      ('etwas Neues', ChatBiometricProblem.failed),
    ]) {
      messenger.setMockMethodCallHandler(
        ChatBiometrics.channel,
        (_) async => throw PlatformException(code: code),
      );
      await expectLater(
        biometrics.read(prompt),
        throwsA(isA<ChatBiometricException>()
            .having((e) => e.problem, 'problem', problem)),
      );
    }
  });
}
