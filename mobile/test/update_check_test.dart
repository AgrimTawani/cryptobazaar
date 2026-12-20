import 'dart:io';

import 'package:cryptobazaar/config.dart';
import 'package:cryptobazaar/update_check.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> release(
  String tag, {
  bool draft = false,
  List<String> apks = const [],
}) => {
  'tag_name': tag,
  'draft': draft,
  'html_url': 'https://github.com/x/y/releases/tag/$tag',
  'assets': [
    for (final a in apks)
      {'name': a, 'browser_download_url': 'https://dl/$tag/$a'},
  ],
};

void main() {
  test('compareVersions orders numerically', () {
    expect(compareVersions('0.10.0', '0.9.9'), 1);
    expect(compareVersions('0.2.0', '0.2.0'), 0);
    expect(compareVersions('0.2.0', '1.0.0'), -1);
    expect(compareVersions('0.2.1+5', '0.2.1'), 0);
  });

  test(
    'pickUpdate returns the newest mobile release, preferring the arm64 APK',
    () {
      final u = pickUpdate([
        release('v9.9.9'), // web release tag, ignored
        release('mobile-v0.4.0', draft: true),
        release(
          'mobile-v0.3.0',
          apks: ['CryptoBazaar-0.3.0.apk', 'CryptoBazaar-0.3.0-arm64.apk'],
        ),
        release('mobile-v0.2.5', apks: ['CryptoBazaar-0.2.5.apk']),
        release('mobile-v0.1.0'),
      ], '0.2.0');
      expect(u?.version, '0.3.0');
      expect(
        u?.downloadUrl.toString(),
        'https://dl/mobile-v0.3.0/CryptoBazaar-0.3.0-arm64.apk',
      );
    },
  );

  test('pickUpdate is null when already up to date', () {
    expect(
      pickUpdate([release('mobile-v0.2.0'), release('mobile-v0.1.0')], '0.2.0'),
      isNull,
    );
  });

  test('AppConfig.appVersion matches pubspec version', () {
    final m = RegExp(
      r'^version:\s*([0-9.]+)',
      multiLine: true,
    ).firstMatch(File('pubspec.yaml').readAsStringSync());
    expect(m?.group(1), AppConfig.appVersion);
  });
}
