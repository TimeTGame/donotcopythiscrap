import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sharix_mobile/generated/l10n/app_localizations.dart';
import 'package:sharix_mobile/src/auth/data/session_controller.dart';
import 'package:sharix_mobile/src/core/presentation/terminology.dart';
import 'package:sharix_mobile/src/core/presentation/async_widgets.dart';
import 'package:sharix_mobile/src/resources/models/resource_models.dart';
import 'package:sharix_mobile/src/resources/presentation/resource_providers.dart';

class ResourcesScreen extends ConsumerWidget {
  const ResourcesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final manifest = ref.watch(sessionControllerProvider).value?.manifest;
    final l10n = AppLocalizations.of(context);
    final resourcePlural = mobileTerm(manifest, l10n, 'resource', 'plural');
    final partnerGenitivePlural = mobileTerm(
      manifest,
      l10n,
      'partner',
      'genitive_plural',
    );
    final async = ref.watch(mobileResourcesProvider);
    return async.when(
      loading: () => const LoadingPane(),
      error:
          (error, stack) => ErrorPane(
            error: error,
            onRetry: () => ref.invalidate(mobileResourcesProvider),
          ),
      data:
          (payload) => RefreshIndicator(
            onRefresh: () => ref.refresh(mobileResourcesProvider.future),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Мои ${resourcePlural.toLowerCase()}',
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                    ),
                    if (payload.canCreate)
                      FilledButton.icon(
                        onPressed: () => context.push('/resources/new'),
                        icon: const Icon(Icons.add),
                        label: const Text('Добавить'),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                if (!payload.available && payload.reason.isNotEmpty)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(payload.reason),
                    ),
                  ),
                if (payload.owned.isEmpty)
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Text('Собственных ресурсов пока нет.'),
                    ),
                  )
                else
                  ...payload.owned.map((item) => _ResourceCard(resource: item)),
                if (payload.shared.isNotEmpty) ...[
                  const SizedBox(height: 20),
                  Text(
                    '$resourcePlural $partnerGenitivePlural',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Эти ресурсы можно использовать в предложениях, но нельзя редактировать.',
                  ),
                  const SizedBox(height: 8),
                  ...payload.shared.map(
                    (item) => _ResourceCard(resource: item),
                  ),
                ],
              ],
            ),
          ),
    );
  }
}

class _ResourceCard extends StatelessWidget {
  const _ResourceCard({required this.resource});

  final MobileResourceSummary resource;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: Icon(
          resource.isOwned
              ? Icons.inventory_2_outlined
              : Icons.handshake_outlined,
        ),
        title: Text(resource.title),
        subtitle: Text(
          [
            resource.companyTitle,
            resource.statusTitle,
            if (resource.address.isNotEmpty) resource.address,
          ].where((value) => value.isNotEmpty).join(' · '),
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => context.push('/resources/${resource.id}'),
      ),
    );
  }
}
