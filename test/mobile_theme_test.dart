import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sharix_mobile/src/app/theme.dart';
import 'package:sharix_mobile/src/core/models/mobile_models.dart';

void main() {
  test('manifest theme reads light and dark CSS token maps', () {
    final manifest = MobileManifest.fromJson({
      'schema_version': 2,
      'service': {'code': 'open', 'name': 'Test', 'short_name': 'Test'},
      'branding': {
        'theme': {
          'code': 'local/test',
          'light': {'--primary': '#123456'},
          'dark': {'--primary': '#abcdef'},
        },
      },
      'links': const <String, dynamic>{},
      'features': const <String, dynamic>{},
      'applications': const <String, dynamic>{},
      'auth': const <String, dynamic>{},
    });

    expect(manifest.theme.code, 'local/test');
    expect(manifest.theme.light['--primary'], '#123456');
    expect(manifest.theme.dark['--primary'], '#abcdef');
  });

  test('dark ThemeData uses the backend dark palette', () {
    final manifest = MobileManifest.fromJson({
      'schema_version': 2,
      'service': {'code': 'open', 'name': 'Test', 'short_name': 'Test'},
      'branding': {
        'theme': {
          'dark': {
            '--primary': '#abcdef',
            '--bs-body-bg': '#101820',
            '--main-bg': '#17212b',
            '--text-color': '#f4f6f8',
          },
        },
      },
      'links': const <String, dynamic>{},
      'features': const <String, dynamic>{},
      'applications': const <String, dynamic>{},
      'auth': const <String, dynamic>{},
    });

    final dark = buildTheme(manifest.theme.dark, brightness: Brightness.dark);

    expect(dark.colorScheme.primary, const Color(0xFFABCDEF));
    expect(dark.scaffoldBackgroundColor, const Color(0xFF101820));
    expect(dark.colorScheme.surface, const Color(0xFF17212B));
  });

  test('CSS colors support web theme formats', () {
    expect(parseCssColor('#318ce7'), const Color(0xFF318CE7));
    expect(parseCssColor('#318ce780'), const Color(0x80318CE7));
    expect(parseCssColor('rgb(49, 140, 231)'), const Color(0xFF318CE7));
    expect(parseCssColor('rgba(49, 140, 231, 0.5)'), isNotNull);
    expect(parseCssColor('hsl(210, 78%, 55%)'), isNotNull);
  });

  test('missing runtime tokens fall back to built-in palettes', () {
    final light = buildTheme(null, brightness: Brightness.light);
    final dark = buildTheme(null, brightness: Brightness.dark);

    expect(light.colorScheme.primary, const Color(0xFF318CE7));
    expect(dark.colorScheme.primary, const Color(0xFF5AA8FF));
    expect(light.scaffoldBackgroundColor, const Color(0xFFFFFFFF));
    expect(dark.scaffoldBackgroundColor, const Color(0xFF3F3F3F));
  });
}
