import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sharix_mobile/src/core/providers/core_providers.dart';
import 'package:sharix_mobile/src/customer_settings/models/customer_settings_models.dart';

final frequentAddressesProvider = FutureProvider.autoDispose<
  FrequentAddressesPayload
>((ref) => ref.watch(customerSettingsRepositoryProvider).frequentAddresses());

final frequentAddressProvider = FutureProvider.autoDispose
    .family<FrequentAddress, int>(
      (ref, id) =>
          ref.watch(customerSettingsRepositoryProvider).frequentAddress(id),
    );

final preferredProvidersProvider = FutureProvider.autoDispose
    .family<PreferredProvidersPayload, int>(
      (ref, serviceId) => ref
          .watch(customerSettingsRepositoryProvider)
          .preferredProviders(serviceId: serviceId > 0 ? serviceId : null),
    );
