import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sharix_mobile/src/app/theme_mode_controller.dart';

void main() {
  test('theme preference defaults to system for unknown stored values', () {
    expect(appThemePreferenceFromStorage(null), AppThemePreference.system);
    expect(appThemePreferenceFromStorage(''), AppThemePreference.system);
    expect(
      appThemePreferenceFromStorage('future-mode'),
      AppThemePreference.system,
    );
  });

  test('theme preference maps persisted values to Material ThemeMode', () {
    expect(appThemePreferenceFromStorage('system').themeMode, ThemeMode.system);
    expect(appThemePreferenceFromStorage('light').themeMode, ThemeMode.light);
    expect(appThemePreferenceFromStorage('dark').themeMode, ThemeMode.dark);
  });
}
