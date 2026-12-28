import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sharix_mobile/src/customer_settings/models/customer_settings_models.dart';
import 'package:sharix_mobile/src/customer_settings/presentation/customer_settings_providers.dart';
import 'package:sharix_mobile/src/location/models/address_models.dart';
import 'package:sharix_mobile/src/location/presentation/address_point_picker.dart';

class OrderAddressField extends ConsumerWidget {
  const OrderAddressField({
    super.key,
    required this.controller,
    required this.label,
    required this.prefixIcon,
    required this.selection,
    required this.onChanged,
    required this.onSelected,
    required this.onUseCurrentLocation,
    this.onFrequentAddressSelected,
    this.selectedFrequentAddressId,
    this.frequentAddressesEnabled = false,
    this.loadingCurrentLocation = false,
    this.isRequired = false,
    this.helperText,
    this.locked = false,
  });

  final TextEditingController controller;
  final String label;
  final IconData prefixIcon;
  final AddressPoint? selection;
  final ValueChanged<String> onChanged;
  final ValueChanged<AddressSelection> onSelected;
  final Future<void> Function() onUseCurrentLocation;
  final ValueChanged<FrequentAddress>? onFrequentAddressSelected;
  final int? selectedFrequentAddressId;
  final bool frequentAddressesEnabled;
  final bool loadingCurrentLocation;
  final bool isRequired;
  final String? helperText;
  final bool locked;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final frequentAddresses =
        frequentAddressesEnabled && !locked
            ? ref.watch(frequentAddressesProvider)
            : null;

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(label, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 12),
            TextFormField(
              controller: controller,
              readOnly: locked,
              onChanged: locked ? null : onChanged,
              decoration: InputDecoration(
                labelText: 'Адрес',
                prefixIcon: Icon(prefixIcon),
                suffixIcon: locked ? const Icon(Icons.lock_outline) : null,
                helperText:
                    helperText ??
                    (selection == null
                        ? 'Введите адрес или выберите способ ниже'
                        : selection!.coordinates),
              ),
              validator:
                  isRequired
                      ? (value) =>
                          value == null || value.trim().isEmpty
                              ? 'Укажите место'
                              : null
                      : null,
            ),
            const SizedBox(height: 8),
            if (locked)
              const Row(
                children: [
                  Icon(Icons.lock_outline, size: 18),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text('Задано предыдущим экраном или предложением.'),
                  ),
                ],
              )
            else
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  TextButton.icon(
                    onPressed:
                        loadingCurrentLocation
                            ? null
                            : () => onUseCurrentLocation(),
                    icon:
                        loadingCurrentLocation
                            ? const SizedBox.square(
                              dimension: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                            : const Icon(Icons.my_location_outlined),
                    label: const Text('Моё местоположение'),
                  ),
                  TextButton.icon(
                    onPressed: () async {
                      final result = await showAddressPointPicker(
                        context,
                        title: label,
                        initialAddress: controller.text.trim(),
                        initialPoint: selection,
                      );
                      if (result != null) onSelected(result);
                    },
                    icon: const Icon(Icons.map_outlined),
                    label: const Text('Карта и поиск'),
                  ),
                  if (frequentAddressesEnabled)
                    _FrequentAddressAction(
                      payload: frequentAddresses,
                      selectedId: selectedFrequentAddressId,
                      onSelected: (address) {
                        if (onFrequentAddressSelected != null) {
                          onFrequentAddressSelected!(address);
                          return;
                        }
                        final selection = address.toAddressSelection();
                        if (selection == null) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'У сохранённого адреса отсутствуют '
                                'координаты.',
                              ),
                            ),
                          );
                          return;
                        }
                        onSelected(selection);
                      },
                      onManage: () async {
                        await context.push('/customer-settings/addresses');
                        ref.invalidate(frequentAddressesProvider);
                      },
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _FrequentAddressAction extends StatelessWidget {
  const _FrequentAddressAction({
    required this.payload,
    required this.selectedId,
    required this.onSelected,
    required this.onManage,
  });

  final AsyncValue<FrequentAddressesPayload>? payload;
  final int? selectedId;
  final ValueChanged<FrequentAddress> onSelected;
  final VoidCallback onManage;

  @override
  Widget build(BuildContext context) {
    final async = payload;
    if (async == null) return const SizedBox.shrink();
    return async.when(
      loading:
          () => TextButton.icon(
            onPressed: null,
            icon: SizedBox.square(
              dimension: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            label: Text('Частые адреса'),
          ),
      error:
          (error, stackTrace) => TextButton.icon(
            onPressed: onManage,
            icon: const Icon(Icons.bookmark_border),
            label: const Text('Частые адреса'),
          ),
      data: (data) {
        if (!data.enabled || data.items.isEmpty) {
          return TextButton.icon(
            onPressed: onManage,
            icon: const Icon(Icons.add_location_alt_outlined),
            label: const Text('Добавить частый адрес'),
          );
        }
        return PopupMenuButton<int>(
          tooltip: 'Выбрать частый адрес',
          onSelected: (id) {
            if (id == -1) {
              onManage();
              return;
            }
            onSelected(data.items.firstWhere((item) => item.id == id));
          },
          itemBuilder:
              (context) => [
                for (final item in data.items)
                  PopupMenuItem(
                    value: item.id,
                    child: ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(
                        item.id == selectedId
                            ? Icons.bookmark
                            : Icons.bookmark_border,
                      ),
                      title: Text(item.title),
                      subtitle:
                          item.address.isEmpty ? null : Text(item.address),
                    ),
                  ),
                const PopupMenuDivider(),
                const PopupMenuItem(
                  value: -1,
                  child: ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(Icons.settings_outlined),
                    title: Text('Управление адресами'),
                  ),
                ),
              ],
          child: const Padding(
            padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.bookmark_border),
                SizedBox(width: 8),
                Text('Частые адреса'),
              ],
            ),
          ),
        );
      },
    );
  }
}
