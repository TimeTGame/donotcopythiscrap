import 'package:flutter/material.dart';
import 'package:sharix_mobile/src/orders/models/order_models.dart';

class OrderProviderSelector extends StatelessWidget {
  const OrderProviderSelector({
    required this.providers,
    required this.selectedId,
    required this.enabled,
    required this.onChanged,
    super.key,
    this.canManagePreferences = false,
    this.onManagePreferences,
    this.executorSingular = 'Исполнитель',
    this.executorPlural = 'Исполнители',
    this.tariffSingular = 'Тариф',
  });

  final List<OrderProviderOption> providers;
  final int? selectedId;
  final bool enabled;
  final ValueChanged<int?> onChanged;
  final bool canManagePreferences;
  final Future<void> Function()? onManagePreferences;
  final String executorSingular;
  final String executorPlural;
  final String tariffSingular;

  @override
  Widget build(BuildContext context) {
    final orderedProviders = _orderedProviders(providers);
    final selectedProvider = _findProvider(orderedProviders, selectedId);
    final hasPreferred = orderedProviders.any((item) => item.isPreferred);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap:
              enabled ? () => _selectProvider(context, orderedProviders) : null,
          child: InputDecorator(
            decoration: InputDecoration(
              labelText: '$executorSingular — необязательно',
              prefixIcon: Icon(Icons.person_search_outlined),
              suffixIcon: Icon(Icons.arrow_drop_down),
              enabled: enabled,
            ),
            isEmpty: false,
            child:
                selectedProvider == null
                    ? const Text('Автоматический подбор')
                    : _ProviderSummary(provider: selectedProvider),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          providers.isEmpty
              ? 'Для выбранного ${tariffSingular.toLowerCase()} сейчас нет ${executorPlural.toLowerCase()} для ручного выбора. Заказ будет направлен на автоматический подбор.'
              : hasPreferred
              ? 'Предпочтительные ${executorPlural.toLowerCase()} показаны первыми. Выбор остаётся необязательным.'
              : 'Можно выбрать конкретное предложение или оставить автоматический подбор.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        if (canManagePreferences && onManagePreferences != null)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: enabled ? () async => onManagePreferences!() : null,
              icon: const Icon(Icons.star_outline),
              label: const Text('Настроить предпочтения'),
            ),
          ),
      ],
    );
  }

  Future<void> _selectProvider(
    BuildContext context,
    List<OrderProviderOption> orderedProviders,
  ) async {
    final result = await showModalBottomSheet<_ProviderSelection>(
      context: context,
      isScrollControlled: true,
      builder:
          (context) => _ProviderSelectionSheet(
            providers: orderedProviders,
            selectedId: selectedId,
            executorSingular: executorSingular,
          ),
    );
    if (result != null) onChanged(result.providerId);
  }
}

class _ProviderSelectionSheet extends StatelessWidget {
  const _ProviderSelectionSheet({
    required this.providers,
    required this.selectedId,
    required this.executorSingular,
  });

  final List<OrderProviderOption> providers;
  final int? selectedId;
  final String executorSingular;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.75,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
              child: Text(
                'Выбор ${executorSingular.toLowerCase()}',
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                children: [
                  ListTile(
                    leading: const Icon(Icons.auto_awesome_outlined),
                    title: const Text('Автоматический подбор'),
                    subtitle: const Text(
                      'Система подберёт доступного исполнителя после размещения заказа.',
                    ),
                    trailing:
                        selectedId == null
                            ? const Icon(Icons.check_circle)
                            : null,
                    onTap:
                        () => Navigator.of(
                          context,
                        ).pop(const _ProviderSelection(null)),
                  ),
                  const Divider(height: 1),
                  if (providers.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(20),
                      child: Text(
                        'Для выбранного тарифа нет предложений для ручного выбора.',
                      ),
                    )
                  else
                    for (final provider in providers)
                      ListTile(
                        leading: Icon(
                          provider.isPreferred
                              ? Icons.star
                              : Icons.person_outline,
                        ),
                        title: Text(provider.title),
                        subtitle:
                            provider.isPreferred
                                ? Text(
                                  provider.preferencePosition == null
                                      ? 'Предпочтительный исполнитель'
                                      : 'Предпочтительный исполнитель · приоритет ${provider.preferencePosition}',
                                )
                                : null,
                        trailing:
                            provider.id == selectedId
                                ? const Icon(Icons.check_circle)
                                : null,
                        onTap:
                            () => Navigator.of(
                              context,
                            ).pop(_ProviderSelection(provider.id)),
                      ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProviderSummary extends StatelessWidget {
  const _ProviderSummary({required this.provider});

  final OrderProviderOption provider;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        if (provider.isPreferred) ...[
          const Icon(Icons.star, size: 18),
          const SizedBox(width: 6),
        ],
        Expanded(
          child: Text(
            provider.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        if (provider.isPreferred) ...[
          const SizedBox(width: 8),
          Text(
            'Предпочтительный',
            style: Theme.of(context).textTheme.labelSmall,
          ),
        ],
      ],
    );
  }
}

class _ProviderSelection {
  const _ProviderSelection(this.providerId);

  final int? providerId;
}

OrderProviderOption? _findProvider(
  List<OrderProviderOption> providers,
  int? providerId,
) {
  if (providerId == null) return null;
  for (final provider in providers) {
    if (provider.id == providerId) return provider;
  }
  return null;
}

List<OrderProviderOption> _orderedProviders(
  List<OrderProviderOption> providers,
) {
  final indexed = providers.indexed.toList();
  indexed.sort((left, right) {
    final leftProvider = left.$2;
    final rightProvider = right.$2;
    final preferredComparison = (leftProvider.isPreferred ? 0 : 1).compareTo(
      rightProvider.isPreferred ? 0 : 1,
    );
    if (preferredComparison != 0) return preferredComparison;

    if (leftProvider.isPreferred && rightProvider.isPreferred) {
      final positionComparison = (leftProvider.preferencePosition ?? 1 << 30)
          .compareTo(rightProvider.preferencePosition ?? 1 << 30);
      if (positionComparison != 0) return positionComparison;
    }

    return left.$1.compareTo(right.$1);
  });
  return [for (final item in indexed) item.$2];
}
