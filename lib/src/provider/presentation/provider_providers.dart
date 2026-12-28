import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sharix_mobile/src/core/providers/core_providers.dart';
import 'package:sharix_mobile/src/provider/data/provider_models.dart';

final providerOffersProvider =
    FutureProvider.autoDispose<ProviderOffersPayload>(
      (ref) => ref.watch(providerRepositoryProvider).offers(),
    );

final providerAvailabilityProvider =
    FutureProvider<ProviderAvailabilitySummary>(
      (ref) => ref.watch(providerRepositoryProvider).availability(),
    );

void invalidateProviderAvailability(WidgetRef ref) {
  ref.invalidate(providerAvailabilityProvider);
  ref.invalidate(providerOffersProvider);
}
