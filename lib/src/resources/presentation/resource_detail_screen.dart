import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sharix_mobile/src/core/presentation/async_widgets.dart';
import 'package:sharix_mobile/src/core/utils/json.dart';
import 'package:sharix_mobile/src/resources/models/resource_models.dart';
import 'package:sharix_mobile/src/resources/presentation/resource_providers.dart';

class ResourceDetailScreen extends ConsumerWidget {
  const ResourceDetailScreen({super.key, required this.resourceId});

  final int resourceId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(mobileResourceDetailProvider(resourceId));
    return async.when(
      loading: () => const LoadingPane(),
      error:
          (error, stack) => ErrorPane(
            error: error,
            onRetry:
                () => ref.invalidate(mobileResourceDetailProvider(resourceId)),
          ),
      data: (payload) {
        final resourceJson = jsonMap(payload['resource']);
        final resource = MobileResourceSummary.fromJson(resourceJson);
        final extension = jsonMap(resourceJson['extension']);
        final valuesBySection = <String, Map<String, dynamic>>{};
        for (final item in jsonList(jsonMap(extension['values'])['sections'])) {
          final section = jsonMap(item);
          valuesBySection[jsonString(section['code'])] = jsonMap(
            section['values'],
          );
        }
        final schemaSections = [
          for (final item in jsonList(jsonMap(extension['schema'])['sections']))
            jsonMap(item),
        ];

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    resource.title,
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                ),
                if (resource.canEdit)
                  FilledButton.tonalIcon(
                    onPressed:
                        () => context.push('/resources/$resourceId/edit'),
                    icon: const Icon(Icons.edit_outlined),
                    label: const Text('Изменить'),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            _InfoCard(
              rows: {
                'Тип': resource.resourceTypeTitle,
                'Компания': resource.companyTitle,
                'Статус': resource.statusTitle,
                'Доступ': resource.accessLabel,
                if (resource.address.isNotEmpty) 'Адрес': resource.address,
                if (resource.location != null)
                  'Координаты': resource.location!.coordinates,
              },
            ),
            for (final section in schemaSections) ...[
              const SizedBox(height: 12),
              _ExtensionSection(
                section: section,
                values:
                    valuesBySection[jsonString(section['code'])] ?? const {},
              ),
            ],
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed:
                  () => context.push('/provider/new?resource=$resourceId'),
              icon: const Icon(Icons.add_business_outlined),
              label: const Text('Разместить предложение с этим ресурсом'),
            ),
          ],
        );
      },
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.rows});
  final Map<String, String> rows;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          for (final entry in rows.entries)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 112,
                    child: Text(
                      entry.key,
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                  ),
                  Expanded(child: Text(entry.value)),
                ],
              ),
            ),
        ],
      ),
    ),
  );
}

class _ExtensionSection extends StatelessWidget {
  const _ExtensionSection({required this.section, required this.values});
  final Map<String, dynamic> section;
  final Map<String, dynamic> values;

  @override
  Widget build(BuildContext context) {
    final rows = <MapEntry<String, String>>[];
    for (final item in jsonList(section['fields'])) {
      final field = jsonMap(item);
      final key = jsonString(field['key']);
      final raw = values[key];
      if (raw == null || raw.toString().trim().isEmpty) continue;
      String choiceLabel(Object? selected) {
        final selectedText = selected?.toString() ?? '';
        for (final choiceObject in jsonList(field['choices'])) {
          final choice = jsonMap(choiceObject);
          if (jsonString(choice['value']) == selectedText) {
            return jsonString(choice['label'], selectedText);
          }
        }
        return selectedText;
      }

      String value;
      if (raw is List) {
        value = raw.map(choiceLabel).join(', ');
      } else if (raw is bool) {
        value = raw ? 'Да' : 'Нет';
      } else if (raw is Map) {
        final map = jsonMap(raw);
        value =
            firstNonEmpty([map['text'], map['name'], map['url']]) ??
            raw.toString();
      } else if (jsonString(field['type']) == 'select' ||
          jsonString(field['type']) == 'choice') {
        value = choiceLabel(raw);
      } else {
        value = raw.toString();
      }
      rows.add(MapEntry(jsonString(field['label'], key), value));
    }
    if (rows.isEmpty) return const SizedBox.shrink();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              firstNonEmpty([section['title'], section['code']]) ?? '',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            for (final row in rows)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 2, child: Text(row.key)),
                    const SizedBox(width: 12),
                    Expanded(flex: 3, child: Text(row.value)),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
