import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Android registers isolated Staffeta connect URI schemes', () async {
    final manifest = await File(
      'android/app/src/main/AndroidManifest.xml',
    ).readAsString();
    final gradle = await File('android/app/build.gradle.kts').readAsString();
    final lint = await File('android/app/lint.xml').readAsString();

    expect(manifest, contains('android.intent.action.VIEW'));
    expect(manifest, contains('android.intent.category.BROWSABLE'));
    expect(manifest, contains('android:scheme="\${appScheme}"'));
    expect(manifest, contains('android:host="connect"'));
    expect(manifest, contains('android.permission.ACCESS_COARSE_LOCATION'));
    expect(manifest, contains('android.permission.CAMERA'));
    expect(manifest, isNot(contains('android.permission.POST_NOTIFICATIONS')));
    expect(manifest, isNot(contains('android.permission.RECORD_AUDIO')));
    expect(manifest, isNot(contains('android.permission.ACCESS_FINE_LOCATION')));
    expect(manifest, isNot(contains('android.permission.ACCESS_BACKGROUND_LOCATION')));
    expect(manifest, contains('android:allowBackup="false"'));
    expect(manifest, contains('android:usesCleartextTraffic="false"'));
    expect(
      manifest,
      contains('android:dataExtractionRules="@xml/data_extraction_rules"'),
    );

    expect(gradle, contains('applicationId = "de.wachbuch.mobile"'));
    expect(
      gradle,
      contains('manifestPlaceholders["appScheme"] = "wachbuch"'),
    );
    expect(
      gradle,
      contains('manifestPlaceholders["appScheme"] = "wachbuch-internal"'),
    );
    expect(gradle, contains('applicationIdSuffix = ".internal"'));
    expect(
      gradle,
      contains('manifestPlaceholders["appLabel"] = "Staffeta Internal"'),
    );
    expect(gradle, contains('warningsAsErrors = true'));
    expect(gradle, contains('REQUIRE_RELEASE_SIGNING'));

    expect(lint, contains('NotificationPermission'));
    expect(
      lint,
      contains(
        r'com\.baseflow\.geolocator\.location\.BackgroundNotification',
      ),
    );
  });

  test('only the direct flavor may install updates itself', () async {
    const permission = 'android.permission.REQUEST_INSTALL_PACKAGES';
    final src = Directory('android/app/src');
    final withPermission = [
      for (final file in src.listSync(recursive: true).whereType<File>())
        if (file.path.endsWith('AndroidManifest.xml') &&
            file.readAsStringSync().contains(permission))
          file.path,
    ];
    expect(withPermission, ['android/app/src/direct/AndroidManifest.xml']);

    final gradle = await File('android/app/build.gradle.kts').readAsString();
    expect(gradle, contains('create("direct")'));
    final release = await File(
      '.github/workflows/android-direct-release.yml',
    ).readAsString();
    expect(release, contains('environment: android-direct'));
    expect(release, contains('refs/heads/main'));
    expect(release, contains('scripts/verify-direct-apk.sh'));
    expect(release, isNot(contains('pull_request')));
  });

  test('Push: Firebase nur auf Abruf, ohne Analytics und ohne Werte im Repo', () async {
    final manifest = await File(
      'android/app/src/main/AndroidManifest.xml',
    ).readAsString();
    final gradle = await File('android/app/build.gradle.kts').readAsString();
    final settings = await File('android/settings.gradle.kts').readAsString();

    expect(
      manifest,
      matches(RegExp(r'FirebaseInitProvider"[^>]*tools:node="remove"')),
    );
    expect(
      manifest,
      matches(RegExp(r'\.PushMessagingService"\s+android:exported="false"')),
    );
    expect(
      manifest,
      matches(
        RegExp(r'firebase_messaging_auto_init_enabled"\s+android:value="false"'),
      ),
    );
    for (final file in [gradle, settings]) {
      expect(file, isNot(contains('com.google.gms')));
      expect(file, isNot(contains(':firebase-analytics')));
    }
    expect(File('android/app/google-services.json').existsSync(), isFalse);

    // Beide Release-Builds bekommen dieselben vier Werte aus den Variablen.
    for (final name in [
      'FIREBASE_PROJECT_ID',
      'FIREBASE_APPLICATION_ID',
      'FIREBASE_API_KEY',
      'FIREBASE_SENDER_ID',
    ]) {
      expect(gradle, contains('"$name"'));
      for (final workflow in ['android-release', 'android-direct-release']) {
        expect(
          File('.github/workflows/$workflow.yml').readAsStringSync(),
          contains('$name: \${{ vars.$name }}'),
        );
      }
    }
  });

  test('Chat-Medien: Systemauswahl statt Rechten auf die Mediathek', () async {
    final src = Directory('android/app/src');
    for (final file in src.listSync(recursive: true).whereType<File>()) {
      if (!file.path.endsWith('AndroidManifest.xml')) continue;
      final manifest = file.readAsStringSync();
      for (final permission in ['READ_MEDIA', 'EXTERNAL_STORAGE', 'RECORD_AUDIO']) {
        expect(manifest, isNot(contains(permission)), reason: file.path);
      }
    }
    // Beide Seiten hören auf denselben Kanal, und Xcode kennt die Datei.
    const channel = '"de.katschko.staffeta/media"';
    final kotlin = File(
      'android/app/src/main/kotlin/de/wachbuch/wachbuch_mobile/ChatMedia.kt',
    );
    expect(await kotlin.readAsString(), contains(channel));
    expect(await File('ios/Runner/ChatMedia.swift').readAsString(), contains(channel));
    expect(
      await File('ios/Runner.xcodeproj/project.pbxproj').readAsString(),
      contains('ChatMedia.swift in Sources */,'),
    );
  });

  test('Biometrie: Schlüssel an die Biometrie gebunden, nicht nur abgefragt', () async {
    const channel = '"de.katschko.staffeta/biometrics"';
    final kotlin = await File(
      'android/app/src/main/kotlin/de/wachbuch/wachbuch_mobile/ChatBiometrics.kt',
    ).readAsString();
    for (final part in [
      channel,
      'setUserAuthenticationRequired(true)',
      'setUserAuthenticationParameters(0, KeyProperties.AUTH_BIOMETRIC_STRONG)',
      'setInvalidatedByBiometricEnrollment(true)',
      'BiometricPrompt.CryptoObject(cipher)',
    ]) {
      expect(kotlin, contains(part));
    }
    final swift = await File('ios/Runner/ChatBiometrics.swift').readAsString();
    for (final part in [
      channel,
      '.biometryCurrentSet',
      'kSecAttrAccessibleWhenPasscodeSetThisDeviceOnly',
    ]) {
      expect(swift, contains(part));
    }
    expect(
      await File('ios/Runner.xcodeproj/project.pbxproj').readAsString(),
      contains('ChatBiometrics.swift in Sources */,'),
    );
    expect(
      await File('ios/Runner/Info.plist').readAsString(),
      contains('NSFaceIDUsageDescription'),
    );
    expect(
      await File('android/app/src/main/AndroidManifest.xml').readAsString(),
      contains('android.permission.USE_BIOMETRIC'),
    );
  });

  test('Android: Berechtigungen stehen in jeder Prüfliste', () async {
    final manifest = await File(
      'android/app/src/main/AndroidManifest.xml',
    ).readAsString();
    final permissions = RegExp(
      r'<uses-permission android:name="([^"]+)"',
    ).allMatches(manifest).map((match) => match.group(1)!).toList();
    expect(permissions, contains('android.permission.INTERNET'));
    for (final path in [
      '.github/workflows/ci.yml',
      '.github/workflows/android-release.yml',
      'scripts/verify-direct-apk.sh',
    ]) {
      final lines = (await File(path).readAsLines()).map((line) => line.trim());
      expect(lines, containsAll(permissions), reason: path);
    }
  });

  test('Push: iOS-Berechtigung in allen drei Konfigurationen', () async {
    final entitlements = await File(
      'ios/Runner/Runner.entitlements',
    ).readAsString();
    final project = await File(
      'ios/Runner.xcodeproj/project.pbxproj',
    ).readAsString();
    expect(entitlements, contains('<key>aps-environment</key>'));
    expect(
      'CODE_SIGN_ENTITLEMENTS = Runner/Runner.entitlements;'
          .allMatches(project)
          .length,
      3,
    );
    expect(File('ios/Podfile').existsSync() &&
        File('ios/Podfile').readAsStringSync().contains('Firebase'), isFalse);
  });

  test('iOS registers production identity and privacy usage descriptions', () async {
    final plist = await File('ios/Runner/Info.plist').readAsString();
    final project = await File(
      'ios/Runner.xcodeproj/project.pbxproj',
    ).readAsString();

    expect(plist, contains('<key>CFBundleURLTypes</key>'));
    expect(plist, contains('<string>wachbuch</string>'));
    expect(plist, contains('<key>NSCameraUsageDescription</key>'));
    expect(plist, contains('Mängelfotos'));
    expect(plist, contains('<key>NSMicrophoneUsageDescription</key>'));
    // Seit 1.2: QR-Code an Fahrzeug oder Gerät (Bezug eines Mangels).
    expect(plist, contains('QR-Codes an einem Fahrzeug oder Gerät'));
    expect(plist, contains('<key>NSPhotoLibraryUsageDescription</key>'));
    expect(plist, contains('<key>NSLocalNetworkUsageDescription</key>'));
    expect(plist, contains('<key>NSLocationWhenInUseUsageDescription</key>'));
    expect(plist, contains('Sonnenaufgang und Sonnenuntergang'));
    // Eigene Ende-zu-Ende-Verschlüsselung: App Store Connect fragt bei jedem Upload.
    expect(plist, isNot(contains('ITSAppUsesNonExemptEncryption')));
    expect(
      project,
      contains('PRODUCT_BUNDLE_IDENTIFIER = de.wachbuch.wachbuchMobile;'),
    );
  });

  test('store release version and policy files stay aligned', () async {
    final pubspec = await File('pubspec.yaml').readAsString();
    final androidRelease = await File(
      '.github/workflows/android-release.yml',
    ).readAsString();
    final testflight = await File(
      '.github/workflows/testflight.yml',
    ).readAsString();
    final iosCi = await File('.github/workflows/ios.yml').readAsString();

    expect(pubspec, contains('version: 1.4.0+16'));
    expect(pubspec, contains('sdk: ^3.12.0'));
    expect(androidRelease, contains('default: 1.4.0'));
    expect(androidRelease, contains('default: "16"'));
    expect(androidRelease, contains('test -f docs/STORE-RELEASE-1.2.md'));
    expect(androidRelease, contains('target_sdk'));
    expect(androidRelease, contains('-ge 36'));
    expect(androidRelease, contains('Store releases must be built from main'));
    // Ein Tag namens „main“ genügt nicht, und Tests laufen ohne Schlüssel.
    for (final workflow in [androidRelease, testflight]) {
      expect(workflow, contains(r'"$GITHUB_REF" != "refs/heads/main"'));
      expect(
        workflow.indexOf('flutter test'),
        lessThan(workflow.indexOf('secrets.')),
      );
    }
    expect(androidRelease, contains('git diff --exit-code -- pubspec.lock'));

    expect(testflight, contains('default: 1.4.0'));
    expect(testflight, contains('default: "16"'));
    expect(testflight, contains('test -f docs/STORE-RELEASE-1.2.md'));
    expect(testflight, contains('Xcode 26 or later'));
    expect(testflight, contains('iOS 26 SDK or later'));
    expect(testflight, contains('xcrun altool --validate-app'));
    expect(testflight, contains('-workspace ios/Runner.xcworkspace'));
    expect(testflight, contains('git diff --exit-code -- pubspec.lock'));
    expect(testflight, contains('de.wachbuch.wachbuchMobile'));
    expect(iosCi, contains('Xcode 26 or later'));

    for (final path in [
      'docs/PRIVACY-POLICY.md',
      'docs/SUPPORT.md',
      'docs/STORE-METADATA.md',
      'docs/STORE-RELEASE-1.0.md',
      'docs/STORE-RELEASE-1.1.md',
      'docs/SECURE-STORAGE-MIGRATION-1.0.md',
    ]) {
      expect(await File(path).exists(), isTrue, reason: '$path must exist');
    }
  });
}
