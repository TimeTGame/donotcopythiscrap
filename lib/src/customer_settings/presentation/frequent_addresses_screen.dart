import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sharix_mobile/src/core/presentation/async_widgets.dart';
import 'package:sharix_mobile/src/core/providers/core_providers.dart';
import 'package:sharix_mobile/src/customer_settings/models/customer_settings_models.dart';
import 'package:sharix_mobile/src/customer_settings/presentation/customer_settings_providers.dart';

class FrequentAddressesScreen extends ConsumerWidget {
  const FrequentAddressesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(frequentAddressesProvider);
    return async.when(
      loading: () => const LoadingPane(),
      error:
          (error, stack) => ErrorPane(
            error: error,
            onRetry: () => ref.invalidate(frequentAddressesProvider),
          ),
      data:
          (payload) => RefreshIndicator(
            onRefresh: () => ref.refresh(frequentAddressesProvider.future),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Частые адреса',
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                    ),
                    FilledButton.icon(
                      onPressed:
                          payload.enabled
                              ? () => _openEditor(context, ref)
                              : null,
                      icon: const Icon(Icons.add),
                      label: const Text('Добавить'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                const Text(
                  'Каждый адрес сохраняется вместе с координатами выбранной точки.',
                ),
                const SizedBox(height: 12),
                if (!payload.enabled)
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Text('Функция отключена на сервере.'),
                    ),
                  )
                else if (payload.items.isEmpty)
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Text('Частые адреса пока не добавлены.'),
                    ),
                  )
                else
                  ...payload.items.map(
                    (item) => _FrequentAddressCard(
                      address: item,
                      onEdit:
                          () => _openEditor(context, ref, addressId: item.id),
                      onDelete: () => _delete(context, ref, item),
                    ),
                  ),
              ],
            ),
          ),
    );
  }

  Future<void> _openEditor(
    BuildContext context,
    WidgetRef ref, {
    int? addressId,
  }) async {
    final path =
        addressId == null
            ? '/customer-settings/addresses/new'
            : '/customer-settings/addresses/$addressId/edit';
    final changed = await context.push<bool>(path);
    if (changed == true) ref.invalidate(frequentAddressesProvider);
  }

  Future<void> _delete(
    BuildContext context,
    WidgetRef ref,
    FrequentAddress address,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder:
          (dialogContext) => AlertDialog(
            title: const Text('Удалить частый адрес?'),
            content: Text('«${address.title}» будет удалён.'),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: const Text('Отмена'),
              ),
              FilledButton(
                onPressed: () => Navigator.of(dialogContext).pop(true),
                child: const Text('Удалить'),
              ),
            ],
          ),
    );
    if (confirmed != true || !context.mounted) return;

    try {
      await ref
          .read(customerSettingsRepositoryProvider)
          .deleteFrequentAddress(address.id);
      ref.invalidate(frequentAddressesProvider);
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Частый адрес удалён.')));
      }
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.toString())));
      }
    }
  }
}

class _FrequentAddressCard extends StatelessWidget {
  const _FrequentAddressCard({
    required this.address,
    required this.onEdit,
    required this.onDelete,
  });

  final FrequentAddress address;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) => Card(
    child: ListTile(
      leading: const Icon(Icons.place_outlined),
      title: Text(address.title),
      subtitle: Text(
        [
          address.address,
          if (address.location != null) address.location!.coordinates,
        ].where((value) => value.isNotEmpty).join('\n'),
      ),
      isThreeLine: address.location != null,
      trailing: PopupMenuButton<String>(
        onSelected: (value) {
          if (value == 'edit') onEdit();
          if (value == 'delete') onDelete();
        },
        itemBuilder:
            (_) => const [
              PopupMenuItem(value: 'edit', child: Text('Изменить')),
              PopupMenuItem(value: 'delete', child: Text('Удалить')),
            ],
      ),
      onTap: onEdit,
    ),
  );
}
