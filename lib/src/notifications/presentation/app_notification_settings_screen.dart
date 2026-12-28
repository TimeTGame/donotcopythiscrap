import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sharix_mobile/generated/l10n/app_localizations.dart';
import 'package:sharix_mobile/src/app/locale_preference_controller.dart';
import 'package:sharix_mobile/src/app/theme_mode_controller.dart';
import 'package:sharix_mobile/src/core/runtime/runtime_config_controller.dart';
import 'package:sharix_mobile/src/notifications/data/attention_controller.dart';

class AppNotificationSettingsScreen extends ConsumerWidget {
  const AppNotificationSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final attentionMode = ref.watch(attentionControllerProvider);
    final themePreference = ref.watch(appThemePreferenceProvider);
    final localePreference = ref.watch(appLocalePreferenceProvider);
    final manifest = ref.watch(runtimeConfigControllerProvider).value?.manifest;
    final localeOptions = selectableLocalePreferences(
      compiledLocales: AppLocalizations.supportedLocales,
      serverAllowedLanguageCodes:
          manifest?.hasLanguageCapabilities == true ? manifest!.uiLanguages : null,
    );
    final l10n = AppLocalizations.of(context);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          l10n.appSettingsTitle,
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: 20),
        Text(
          l10n.appSettingsAppearanceTitle,
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 6),
        Text(
          l10n.appSettingsAppearanceDescription,
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const SizedBox(height: 10),
        Card(
          child: Column(
            children: [
              for (final option in AppThemePreference.values)
                RadioListTile<AppThemePreference>(
                  value: option,
                  groupValue: themePreference,
                  title: Text(switch (option) {
                    AppThemePreference.system => l10n.themeSystem,
                    AppThemePreference.light => l10n.themeLight,
                    AppThemePreference.dark => l10n.themeDark,
                  }),
                  secondary: Icon(switch (option) {
                    AppThemePreference.system => Icons.brightness_auto_outlined,
                    AppThemePreference.light => Icons.light_mode_outlined,
                    AppThemePreference.dark => Icons.dark_mode_outlined,
                  }),
                  onChanged: (value) {
                    if (value != null) {
                      ref
                          .read(appThemePreferenceProvider.notifier)
                          .setPreference(value);
                    }
                  },
                ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Text(
          l10n.appSettingsLanguageTitle,
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 6),
        Text(
          l10n.appSettingsLanguageDescription,
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const SizedBox(height: 10),
        Card(
          child: Column(
            children: [
              for (final option in localeOptions)
                RadioListTile<AppLocalePreference>(
                  value: option,
                  groupValue: localePreference,
                  title: Text(switch (option) {
                    AppLocalePreference.service => l10n.languageServiceDefault,
                    AppLocalePreference.ru => l10n.languageRussian,
                    AppLocalePreference.en => l10n.languageEnglish,
                  }),
                  secondary: Icon(switch (option) {
                    AppLocalePreference.service => Icons.language_outlined,
                    AppLocalePreference.ru => Icons.translate_outlined,
                    AppLocalePreference.en => Icons.translate_outlined,
                  }),
                  onChanged: (value) {
                    if (value != null) {
                      ref
                          .read(appLocalePreferenceProvider.notifier)
                          .setPreference(value);
                    }
                  },
                ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Text(
          l10n.appSettingsAttentionTitle,
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 6),
        Text(
          l10n.appSettingsAttentionDescription,
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const SizedBox(height: 10),
        Card(
          child: Column(
            children: [
              for (final option in AttentionMode.values)
                RadioListTile<AttentionMode>(
                  value: option,
                  groupValue: attentionMode,
                  title: Text(switch (option) {
                    AttentionMode.sound => l10n.attentionSound,
                    AttentionMode.vibration => l10n.attentionVibration,
                    AttentionMode.off => l10n.attentionOff,
                  }),
                  secondary: Icon(switch (option) {
                    AttentionMode.sound => Icons.volume_up_outlined,
                    AttentionMode.vibration => Icons.vibration,
                    AttentionMode.off => Icons.notifications_off_outlined,
                  }),
                  onChanged: (value) {
                    if (value != null) {
                      ref
                          .read(attentionControllerProvider.notifier)
                          .setMode(value);
                    }
                  },
                ),
            ],
          ),
        ),
      ],
    );
  }
}
