import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sharix_mobile/src/core/presentation/async_widgets.dart';
import 'package:sharix_mobile/src/core/providers/core_providers.dart';
import 'package:sharix_mobile/src/customer_settings/models/customer_settings_models.dart';
import 'package:sharix_mobile/src/customer_settings/presentation/customer_settings_providers.dart';

class PreferredProvidersScreen extends ConsumerStatefulWidget {
  const PreferredProvidersScreen({super.key});

  @override
  ConsumerState<PreferredProvidersScreen> createState() =>
      _PreferredProvidersScreenState();
}

class _PreferredProvidersScreenState
    extends ConsumerState<PreferredProvidersScreen> {
  int _serviceId = 0;
  int? _localItemsServiceId;
  List<PreferredProviderPreference>? _localItems;
  bool _mutating = false;

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(preferredProvidersProvider(_serviceId));
    return async.when(
      loading: () => const LoadingPane(),
      error:
          (error, stack) => ErrorPane(
            error: error,
            onRetry:
                () => ref.invalidate(preferredProvidersProvider(_serviceId)),
          ),
      data: _buildPayload,
    );
  }

  Widget _buildPayload(PreferredProvidersPayload payload) {
    if (!payload.enabled) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text('Функция отключена на сервере.'),
        ),
      );
    }

    final services = payload.serviceChoices;
    if (_serviceId == 0 && services.isNotEmpty) {
      final initialServiceId =
          payload.items.isNotEmpty
              ? payload.items.first.serviceId
              : services.first.id;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || _serviceId != 0) return;
        setState(() => _serviceId = initialServiceId);
      });
    }

    final selectedExists = services.any((item) => item.id == _serviceId);
    if (_serviceId > 0 && !selectedExists && services.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || services.any((item) => item.id == _serviceId)) return;
        setState(() {
          _serviceId = services.first.id;
          _localItems = null;
          _localItemsServiceId = null;
        });
      });
    }
    final selectedServiceId = selectedExists ? _serviceId : null;
    final items =
        _localItemsServiceId == _serviceId && _localItems != null
            ? _localItems!
            : payload.items;

    return Column(
      children: [
        if (_mutating) const LinearProgressIndicator(),
        Expanded(
          child: RefreshIndicator(
            onRefresh:
                () =>
                    ref.refresh(preferredProvidersProvider(_serviceId).future),
            child: CustomScrollView(
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                  sliver: SliverList(
                    delegate: SliverChildListDelegate([
                      Text(
                        'Предпочтительные исполнители',
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Для каждого тарифа можно сохранить до ${payload.limit} исполнителей. Порядок используется как приоритет.',
                      ),
                      const SizedBox(height: 16),
                      DropdownButtonFormField<int>(
                        key: ValueKey(selectedServiceId),
                        initialValue: selectedServiceId,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Тариф',
                          prefixIcon: Icon(Icons.design_services_outlined),
                        ),
                        items: [
                          for (final service in services)
                            DropdownMenuItem(
                              value: service.id,
                              child: Text(
                                service.title,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                        ],
                        onChanged:
                            _mutating
                                ? null
                                : (value) {
                                  if (value == null || value == _serviceId)
                                    return;
                                  setState(() {
                                    _serviceId = value;
                                    _localItems = null;
                                    _localItemsServiceId = null;
                                  });
                                },
                      ),
                      const SizedBox(height: 12),
                      if (services.isEmpty)
                        const Card(
                          child: Padding(
                            padding: EdgeInsets.all(16),
                            child: Text(
                              'Нет тарифов с доступными предложениями исполнителей.',
                            ),
                          ),
                        )
                      else if (_serviceId == 0)
                        const Card(
                          child: Padding(
                            padding: EdgeInsets.all(16),
                            child: Text('Загрузка выбранного тарифа…'),
                          ),
                        )
                      else ...[
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Сохранено: ${items.length} из ${payload.limit}',
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                            ),
                            FilledButton.icon(
                              onPressed:
                                  _mutating ||
                                          items.length >= payload.limit ||
                                          payload.availableProviders.isEmpty
                                      ? null
                                      : () => _addProvider(payload),
                              icon: const Icon(Icons.person_add_alt_1_outlined),
                              label: const Text('Добавить'),
                            ),
                          ],
                        ),
                        if (items.length >= payload.limit) ...[
                          const SizedBox(height: 8),
                          Text(
                            'Достигнуто максимальное количество исполнителей.',
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.primary,
                            ),
                          ),
                        ] else if (payload.availableProviders.isEmpty) ...[
                          const SizedBox(height: 8),
                          const Text(
                            'Других активных исполнителей для этого тарифа нет.',
                          ),
                        ],
                      ],
                    ]),
                  ),
                ),
                if (_serviceId > 0 && items.isEmpty)
                  const SliverPadding(
                    padding: EdgeInsets.symmetric(horizontal: 16),
                    sliver: SliverToBoxAdapter(
                      child: Card(
                        child: Padding(
                          padding: EdgeInsets.all(16),
                          child: Text(
                            'Предпочтительные исполнители для тарифа не добавлены.',
                          ),
                        ),
                      ),
                    ),
                  )
                else if (_serviceId > 0)
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                    sliver: SliverReorderableList(
                      itemCount: items.length,
                      onReorder:
                          (oldIndex, newIndex) =>
                              _reorder(items, oldIndex, newIndex),
                      itemBuilder: (context, index) {
                        final item = items[index];
                        return _PreferredProviderCard(
                          key: ValueKey(item.id),
                          item: item,
                          index: index,
                          enabled: !_mutating,
                          onDelete: () => _deleteProvider(item),
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _addProvider(PreferredProvidersPayload payload) async {
    final providerId = await showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      builder:
          (sheetContext) => SafeArea(
            child: ListView(
              shrinkWrap: true,
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              children: [
                Text(
                  'Добавить исполнителя',
                  style: Theme.of(sheetContext).textTheme.titleLarge,
                ),
                const SizedBox(height: 8),
                for (final provider in payload.availableProviders)
                  ListTile(
                    leading: const Icon(Icons.person_outline),
                    title: Text(provider.title),
                    subtitle:
                        provider.companyTitle.isEmpty ||
                                provider.title.contains(provider.companyTitle)
                            ? null
                            : Text(provider.companyTitle),
                    trailing: const Icon(Icons.add),
                    onTap: () => Navigator.of(sheetContext).pop(provider.id),
                  ),
              ],
            ),
          ),
    );
    if (providerId == null || !mounted) return;

    await _mutate(() async {
      await ref
          .read(customerSettingsRepositoryProvider)
          .addPreferredProvider(serviceId: _serviceId, providerId: providerId);
    }, successMessage: 'Исполнитель добавлен в предпочтения.');
  }

  Future<void> _deleteProvider(PreferredProviderPreference item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder:
          (dialogContext) => AlertDialog(
            title: const Text('Удалить исполнителя?'),
            content: Text(
              '«${item.provider.title}» будет удалён из предпочтений этого тарифа.',
            ),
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
    if (confirmed != true || !mounted) return;

    await _mutate(() async {
      await ref
          .read(customerSettingsRepositoryProvider)
          .deletePreferredProvider(item.id);
    }, successMessage: 'Исполнитель удалён из предпочтений.');
  }

  Future<void> _reorder(
    List<PreferredProviderPreference> source,
    int oldIndex,
    int newIndex,
  ) async {
    if (_mutating || oldIndex == newIndex) return;
    final reordered = List<PreferredProviderPreference>.of(source);
    if (newIndex > oldIndex) newIndex -= 1;
    if (newIndex == oldIndex) return;
    final item = reordered.removeAt(oldIndex);
    reordered.insert(newIndex, item);

    setState(() {
      _localItemsServiceId = _serviceId;
      _localItems = reordered;
    });

    await _mutate(() async {
      await ref
          .read(customerSettingsRepositoryProvider)
          .reorderPreferredProviders(
            serviceId: _serviceId,
            preferenceIds: [for (final item in reordered) item.id],
          );
    }, rollbackLocalOrderOnError: true);
  }

  Future<void> _mutate(
    Future<void> Function() action, {
    String? successMessage,
    bool rollbackLocalOrderOnError = false,
  }) async {
    if (_mutating) return;
    setState(() => _mutating = true);
    try {
      await action();
      ref.invalidate(preferredProvidersProvider(_serviceId));
      if (successMessage != null && mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(successMessage)));
      }
    } catch (error) {
      if (rollbackLocalOrderOnError && mounted) {
        setState(() {
          _localItems = null;
          _localItemsServiceId = null;
        });
      }
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.toString())));
      }
    } finally {
      if (mounted) {
        setState(() {
          _mutating = false;
          _localItems = null;
          _localItemsServiceId = null;
        });
      }
    }
  }
}

class _PreferredProviderCard extends StatelessWidget {
  const _PreferredProviderCard({
    super.key,
    required this.item,
    required this.index,
    required this.enabled,
    required this.onDelete,
  });

  final PreferredProviderPreference item;
  final int index;
  final bool enabled;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final details = [
      if (item.provider.companyTitle.isNotEmpty &&
          !item.provider.title.contains(item.provider.companyTitle))
        item.provider.companyTitle,
      if (!item.provider.active) 'Предложение сейчас недоступно',
    ];
    return Card(
      margin: const EdgeInsets.only(top: 8),
      child: ListTile(
        leading: CircleAvatar(child: Text('${index + 1}')),
        title: Text(item.provider.title),
        subtitle: details.isEmpty ? null : Text(details.join('\n')),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              tooltip: 'Удалить',
              onPressed: enabled ? onDelete : null,
              icon: const Icon(Icons.delete_outline),
            ),
            ReorderableDragStartListener(
              index: index,
              enabled: enabled,
              child: const Padding(
                padding: EdgeInsets.all(12),
                child: Icon(Icons.drag_handle),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
