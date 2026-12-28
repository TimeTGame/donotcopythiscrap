import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sharix_mobile/src/core/presentation/async_widgets.dart';
import 'package:sharix_mobile/src/core/providers/core_providers.dart';
import 'package:sharix_mobile/src/location/data/location_providers.dart';
import 'package:sharix_mobile/src/provider/data/provider_models.dart';
import 'package:sharix_mobile/src/provider/presentation/provider_availability_controls.dart';
import 'package:sharix_mobile/src/provider/presentation/provider_providers.dart';

class ProviderScreen extends ConsumerStatefulWidget {
  const ProviderScreen({super.key});

  @override
  ConsumerState<ProviderScreen> createState() => _ProviderScreenState();
}

class _ProviderScreenState extends ConsumerState<ProviderScreen> {
  final Set<int> _busyOffers = <int>{};

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(providerOffersProvider);
    return async.when(
      loading: () => const LoadingPane(),
      error:
          (error, stack) => ErrorPane(
            error: error,
            onRetry: () => ref.invalidate(providerOffersProvider),
          ),
      data:
          (payload) => RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(providerOffersProvider);
              ref.invalidate(providerAvailabilityProvider);
              await ref.read(providerOffersProvider.future);
            },
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Активные предложения',
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                    ),
                    FilledButton.tonalIcon(
                      onPressed: () => context.push('/provider/new'),
                      icon: const Icon(Icons.add),
                      label: const Text('Добавить'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'Для каждого предложения можно отдельно настроить доступность и Gap.',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 12),
                if (payload.active.isEmpty)
                  const _EmptySection(
                    text: 'Активные предложения не настроены.',
                  )
                else
                  for (final offer in payload.active) _activeOfferCard(offer),
                const SizedBox(height: 24),
                Text(
                  'Неактивные предложения',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 8),
                if (payload.inactive.isEmpty)
                  const _EmptySection(text: 'Неактивных предложений нет.')
                else
                  for (final offer in payload.inactive)
                    _inactiveOfferCard(offer),
              ],
            ),
          ),
    );
  }

  Widget _activeOfferCard(ProviderOffer offer) {
    final busy = _busyOffers.contains(offer.id);
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.badge_outlined),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    offer.displayTitle,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                Switch.adaptive(
                  value: offer.available,
                  onChanged:
                      busy ? null : (value) => _setOfferAvailable(offer, value),
                ),
              ],
            ),
            if (offer.resourceTitle.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text('Ресурс: ${offer.resourceTitle}'),
            ],
            const SizedBox(height: 8),
            _OfferRatingSummary(summary: offer.ratingSummary),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: OutlinedButton.icon(
                onPressed: busy ? null : () => _changeOfferGap(offer),
                icon: const Icon(Icons.timer_outlined, size: 18),
                label: Text('Gap: ${offer.gap}'),
              ),
            ),
            if (busy) const LinearProgressIndicator(),
          ],
        ),
      ),
    );
  }

  Widget _inactiveOfferCard(ProviderOffer offer) => Card(
    child: ListTile(
      leading: const Icon(Icons.pause_circle_outline),
      title: Text(offer.displayTitle),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            offer.activityLabel.isEmpty
                ? 'Предложение неактивно'
                : offer.activityLabel,
          ),
          const SizedBox(height: 6),
          _OfferRatingSummary(summary: offer.ratingSummary),
        ],
      ),
    ),
  );

  Future<void> _setOfferAvailable(ProviderOffer offer, bool value) async {
    await _runForOffer(offer.id, () async {
      final location =
          value ? await ref.read(locationServiceProvider).current() : null;
      await ref
          .read(providerRepositoryProvider)
          .updateOffer(offer.id, available: value, location: location);
    });
  }

  Future<void> _changeOfferGap(ProviderOffer offer) async {
    final value = await showProviderGapDialog(
      context,
      initialValue: offer.gap,
      mixed: false,
      title: 'Gap предложения',
    );
    if (value == null || !mounted) return;
    await _runForOffer(
      offer.id,
      () => ref
          .read(providerRepositoryProvider)
          .updateOffer(offer.id, gap: value),
    );
  }

  Future<void> _runForOffer(
    int offerId,
    Future<Object?> Function() action,
  ) async {
    setState(() => _busyOffers.add(offerId));
    try {
      await action();
      invalidateProviderAvailability(ref);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.toString())));
      }
    } finally {
      if (mounted) setState(() => _busyOffers.remove(offerId));
    }
  }
}

class _OfferRatingSummary extends StatelessWidget {
  const _OfferRatingSummary({required this.summary});

  final ProviderRatingSummary summary;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 16,
    runSpacing: 6,
    children: [
      _RatingCount(
        icon: Icons.thumb_down_alt,
        color: Colors.red,
        count: summary.negativeCount,
        tooltip: summary.negativeLabel,
      ),
      _RatingCount(
        icon: Icons.thumb_up_alt,
        color: Colors.green,
        count: summary.normalCount,
        tooltip: summary.normalLabel,
      ),
      _RatingCount(
        icon: Icons.favorite,
        color: Theme.of(context).colorScheme.primary,
        count: summary.positiveCount,
        tooltip: summary.positiveLabel,
      ),
    ],
  );
}

class _RatingCount extends StatelessWidget {
  const _RatingCount({
    required this.icon,
    required this.color,
    required this.count,
    required this.tooltip,
  });

  final IconData icon;
  final Color color;
  final int count;
  final String tooltip;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: tooltip,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 18, color: color),
        const SizedBox(width: 4),
        Text('$count'),
      ],
    ),
  );
}

class _EmptySection extends StatelessWidget {
  const _EmptySection({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(padding: const EdgeInsets.all(20), child: Text(text)),
  );
}
