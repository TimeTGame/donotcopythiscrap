import 'package:flutter_test/flutter_test.dart';
import 'package:sharix_mobile/src/core/models/mobile_models.dart';

void main() {
  test('manifest parses UI and content language capabilities independently', () {
    final manifest = MobileManifest.fromJson({
      'languages': {
        'ui': ['ru'],
        'content': ['ru', 'en'],
        'content_primary': 'ru',
        'content_translation': {'available': false},
      },
    });

    expect(manifest.hasLanguageCapabilities, isTrue);
    expect(manifest.uiLanguages, ['ru']);
    expect(manifest.contentLanguages, ['ru', 'en']);
    expect(manifest.contentPrimaryLanguage, 'ru');
    expect(manifest.contentTranslationAvailable, isFalse);
  });

  test('old schema-v2 manifest remains compatible when languages are absent', () {
    final manifest = MobileManifest.fromJson(const {});

    expect(manifest.hasLanguageCapabilities, isFalse);
    expect(manifest.uiLanguages, isEmpty);
    expect(manifest.contentLanguages, isEmpty);
    expect(manifest.contentPrimaryLanguage, 'ru');
  });
}
