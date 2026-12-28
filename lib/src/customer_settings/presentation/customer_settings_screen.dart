import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sharix_mobile/src/auth/data/session_controller.dart';
import 'package:sharix_mobile/src/core/providers/core_providers.dart';
import 'package:sharix_mobile/src/customer_settings/models/customer_settings_models.dart';

class CustomerSettingsScreen extends ConsumerWidget {
  const CustomerSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(buildProfileProvider);
    final session = ref.watch(sessionControllerProvider).value;
    final bootstrap = session?.bootstrap;
    final available = customerOrderSettingsAvailable(
      profile: profile,
      manifest: session?.manifest,
      bootstrap: bootstrap,
    );

    if (!available || bootstrap == null) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Настройки заказов недоступны для текущего пользователя или сборки.',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          'Настройки заказов',
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: 8),
        const Text(
          'Сохраните часто используемые адреса и настройте приоритет исполнителей для отдельных тарифов.',
        ),
        const SizedBox(height: 16),
        if (bootstrap.canManageFrequentAddresses)
          Card(
            child: ListTile(
              leading: const Icon(Icons.location_on_outlined),
              title: const Text('Частые адреса'),
              subtitle: const Text(
                'Адреса и точки на карте для последующего оформления заказов',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.push('/customer-settings/addresses'),
            ),
          ),
        if (bootstrap.canManagePreferredProviders)
          Card(
            child: ListTile(
              leading: const Icon(Icons.star_outline),
              title: const Text('Предпочтительные исполнители'),
              subtitle: const Text(
                'До пяти исполнителей для каждого тарифа с заданным порядком',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap:
                  () => context.push('/customer-settings/preferred-providers'),
            ),
          ),
      ],
    );
  }
}
