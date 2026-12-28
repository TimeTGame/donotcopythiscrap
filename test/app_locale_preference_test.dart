import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sharix_mobile/src/app/locale_preference_controller.dart';

void main() {
  const compiled = [Locale('ru'), Locale('en')];

  test('locale preference defaults to Service for unknown stored values', () {
    expect(appLocalePreferenceFromStorage(null), AppLocalePreference.service);
    expect(appLocalePreferenceFromStorage(''), AppLocalePreference.service);
    expect(
      appLocalePreferenceFromStorage('future-language'),
      AppLocalePreference.service,
    );
  });

  test('explicit locale preferences override Service default', () {
    expect(AppLocalePreference.ru.resolve('en').languageCode, 'ru');
    expect(AppLocalePreference.en.resolve('ru').languageCode, 'en');
  });

  test('Service preference preserves supported defaultLocale language', () {
    expect(AppLocalePreference.service.resolve('ru').languageCode, 'ru');
    expect(AppLocalePreference.service.resolve('en').languageCode, 'en');
    expect(AppLocalePreference.service.resolve('en-US').languageCode, 'en');
    expect(AppLocalePreference.service.resolve('ru_RU').languageCode, 'ru');
  });

  test('unsupported Service locale falls back to Russian', () {
    expect(AppLocalePreference.service.resolve('de').languageCode, 'ru');
  });

  test('server ru exposes Service and Russian only', () {
    expect(
      selectableLocalePreferences(
        compiledLocales: compiled,
        serverAllowedLanguageCodes: const ['ru'],
      ),
      [AppLocalePreference.service, AppLocalePreference.ru],
    );
  });

  test('server ru,en exposes both compiled languages', () {
    expect(
      selectableLocalePreferences(
        compiledLocales: compiled,
        serverAllowedLanguageCodes: const ['ru', 'en'],
      ),
      AppLocalePreference.values,
    );
  });

  test('server language unavailable in build is hidden without a crash', () {
    expect(
      selectableLocalePreferences(
        compiledLocales: compiled,
        serverAllowedLanguageCodes: const ['de'],
      ),
      [AppLocalePreference.service],
    );
    expect(
      resolveAppLocalePreference(
        AppLocalePreference.service,
        serviceDefaultLocale: 'de',
        compiledLocales: compiled,
        serverAllowedLanguageCodes: const ['de'],
      ).languageCode,
      'ru',
    );
  });

  test('capabilities unavailable preserves previous compiled-locale fallback', () {
    expect(
      selectableLocalePreferences(compiledLocales: compiled),
      AppLocalePreference.values,
    );
    expect(
      resolveAppLocalePreference(
        AppLocalePreference.service,
        serviceDefaultLocale: 'en-US',
        compiledLocales: compiled,
      ).languageCode,
      'en',
    );
  });

  test('persisted unsupported override falls back to allowed Service locale', () {
    expect(
      resolveAppLocalePreference(
        AppLocalePreference.en,
        serviceDefaultLocale: 'en',
        compiledLocales: compiled,
        serverAllowedLanguageCodes: const ['ru'],
      ).languageCode,
      'ru',
    );
  });
}
