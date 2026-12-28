import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sharix_mobile/src/core/providers/core_providers.dart';
import 'package:sharix_mobile/src/location/data/geocoding_repository.dart';
import 'package:sharix_mobile/src/location/data/location_service.dart';
import 'package:sharix_mobile/src/location/data/provider_track_recorder.dart';

final locationServiceProvider = Provider<LocationService>(
  (ref) => LocationService(ref.watch(buildProfileProvider)),
);

final geocodingRepositoryProvider = Provider<GeocodingRepository>(
  (ref) => GeocodingRepository(ref.watch(apiClientProvider)),
);

final providerTrackRecorderProvider = Provider<ProviderTrackRecorder>(
  (ref) => ProviderTrackRecorder(ref.watch(ordersRepositoryProvider)),
);
