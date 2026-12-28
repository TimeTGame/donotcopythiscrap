export 'package:sharix_mobile/src/core/providers/base_providers.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sharix_mobile/src/auth/data/auth_repository.dart';
import 'package:sharix_mobile/src/catalog/data/catalog_repository.dart';
import 'package:sharix_mobile/src/constructor/data/constructor_repository.dart';
import 'package:sharix_mobile/src/core/data/mobile_repository.dart';
import 'package:sharix_mobile/src/core/providers/base_providers.dart';
import 'package:sharix_mobile/src/customer_settings/data/customer_settings_repository.dart';
import 'package:sharix_mobile/src/orders/data/orders_repository.dart';
import 'package:sharix_mobile/src/payments/data/payments_repository.dart';
import 'package:sharix_mobile/src/profile/data/avatar_repository.dart';
import 'package:sharix_mobile/src/profile/data/client_profile_repository.dart';
import 'package:sharix_mobile/src/provider/data/provider_repository.dart';
import 'package:sharix_mobile/src/resources/data/resources_repository.dart';

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AuthRepository(
    ref.watch(apiClientProvider),
    ref.watch(secureStorageProvider),
  ),
);
final mobileRepositoryProvider = Provider<MobileRepository>(
  (ref) => MobileRepository(ref.watch(apiClientProvider)),
);
final ordersRepositoryProvider = Provider<OrdersRepository>(
  (ref) => OrdersRepository(ref.watch(apiClientProvider)),
);
final customerSettingsRepositoryProvider = Provider<CustomerSettingsRepository>(
  (ref) => CustomerSettingsRepository(ref.watch(apiClientProvider)),
);
final clientProfileRepositoryProvider = Provider<ClientProfileRepository>(
  (ref) => ClientProfileRepository(ref.watch(apiClientProvider)),
);
final avatarRepositoryProvider = Provider<AvatarRepository>(
  (ref) => AvatarRepository(ref.watch(apiClientProvider)),
);
final catalogRepositoryProvider = Provider<CatalogRepository>(
  (ref) => CatalogRepository(ref.watch(apiClientProvider)),
);
final providerRepositoryProvider = Provider<ProviderRepository>(
  (ref) => ProviderRepository(ref.watch(apiClientProvider)),
);
final resourcesRepositoryProvider = Provider<ResourcesRepository>(
  (ref) => ResourcesRepository(ref.watch(apiClientProvider)),
);
final constructorRepositoryProvider = Provider<ConstructorRepository>(
  (ref) => ConstructorRepository(ref.watch(apiClientProvider)),
);
final paymentsRepositoryProvider = Provider<PaymentsRepository>(
  (ref) => PaymentsRepository(
    ref.watch(apiClientProvider),
    ref.watch(ordersRepositoryProvider),
  ),
);
