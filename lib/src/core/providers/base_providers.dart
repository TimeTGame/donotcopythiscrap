import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sharix_mobile/src/config/build_profile.dart';
import 'package:sharix_mobile/src/core/network/api_client.dart';
import 'package:sharix_mobile/src/core/storage/manifest_cache.dart';
import 'package:sharix_mobile/src/core/storage/secure_storage.dart';

final buildProfileProvider = Provider<BuildProfile>(
  (ref) => throw StateError('BuildProfile was not provided'),
);

final secureStorageProvider = Provider<SecureAppStorage>(
  (ref) => SecureAppStorage(),
);

final manifestCacheProvider = Provider<ManifestCache>((ref) => ManifestCache());

final apiClientProvider = Provider<ApiClient>(
  (ref) => ApiClient(
    profile: ref.watch(buildProfileProvider),
    storage: ref.watch(secureStorageProvider),
  ),
);
