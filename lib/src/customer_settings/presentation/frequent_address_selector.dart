import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sharix_mobile/src/customer_settings/models/customer_settings_models.dart';
import 'package:sharix_mobile/src/customer_settings/presentation/customer_settings_providers.dart';

class FrequentAddressSelector extends ConsumerWidget {
  const FrequentAddressSelector({
    super.key,
    required this.label,
    required this.selectedId,
    required this.onSelected,
    required this.onCleared,
  });

  final String label;
  final int? selectedId;
  final ValueChanged<FrequentAddress> onSelected;
  final VoidCallback onCleared;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(frequentAddressesProvider);

    return async.when(
      loading:
          () => InputDecorator(
            decoration: InputDecoration(
              labelText: label,
              prefixIcon: const Icon(Icons.bookmark_border),
            ),
            child: const Row(
              children: [
                SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
                SizedBox(width: 12),
                Expanded(child: Text('Загрузка частых адресов...')),
              ],
            ),
          ),
      error:
          (error, stackTrace) => InputDecorator(
            decoration: InputDecoration(
              labelText: label,
              prefixIcon: const Icon(Icons.bookmark_border),
              errorText: 'Не удалось загрузить частые адреса',
            ),
            child: Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: () => ref.invalidate(frequentAddressesProvider),
                icon: const Icon(Icons.refresh),
                label: const Text('Повторить'),
              ),
            ),
          ),
      data: (payload) {
        if (!payload.enabled) return const SizedBox.shrink();
        if (payload.items.isEmpty) {
          return OutlinedButton.icon(
            onPressed: () => _openAddressSettings(context, ref),
            icon: const Icon(Icons.add_location_alt_outlined),
            label: const Text('Добавить частый адрес'),
          );
        }

        final selectedExists = payload.items.any(
          (item) => item.id == selectedId,
        );
        final effectiveSelectedId = selectedExists ? selectedId : null;
        final itemIds = payload.items.map((item) => item.id).join('-');

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DropdownButtonFormField<int?>(
              key: ValueKey(
                'frequent-address-$label-$effectiveSelectedId-$itemIds',
              ),
              initialValue: effectiveSelectedId,
              isExpanded: true,
              decoration: InputDecoration(
                labelText: label,
                prefixIcon: const Icon(Icons.bookmark_border),
              ),
              items: [
                const DropdownMenuItem<int?>(
                  value: null,
                  child: Text('Не использовать сохранённый адрес'),
                ),
                for (final item in payload.items)
                  DropdownMenuItem<int?>(
                    value: item.id,
                    child: Text(
                      item.title.isEmpty
                          ? item.address
                          : '${item.title} — ${item.address}',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
              onChanged: (value) {
                if (value == null) {
                  onCleared();
                  return;
                }
                onSelected(
                  payload.items.firstWhere((item) => item.id == value),
                );
              },
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () => _openAddressSettings(context, ref),
                icon: const Icon(Icons.settings_outlined, size: 18),
                label: const Text('Управление адресами'),
              ),
            ),
          ],
        );
      },
    );
  }

  Future<void> _openAddressSettings(BuildContext context, WidgetRef ref) async {
    await context.push('/customer-settings/addresses');
    ref.invalidate(frequentAddressesProvider);
  }
}
