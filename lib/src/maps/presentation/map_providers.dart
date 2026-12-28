import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sharix_mobile/src/core/providers/core_providers.dart';
import 'package:sharix_mobile/src/maps/data/map_models.dart';
import 'package:sharix_mobile/src/maps/data/map_repository.dart';

final mapRepositoryProvider = Provider<MapRepository>(
  (ref) => MapRepository(ref.watch(apiClientProvider)),
);

final mobileMapProvider = FutureProvider.autoDispose<MobileMapPayload>(
  (ref) => ref.watch(mapRepositoryProvider).objects(),
);
