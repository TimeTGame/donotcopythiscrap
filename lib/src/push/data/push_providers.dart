import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sharix_mobile/src/core/providers/core_providers.dart';
import 'package:sharix_mobile/src/push/data/push_service.dart';

final pushServiceProvider = Provider<PushService>((ref) {
  final service = PushService(
    profile: ref.watch(buildProfileProvider),
    api: ref.watch(apiClientProvider),
    storage: ref.watch(secureStorageProvider),
  );
  ref.onDispose(service.dispose);
  return service;
});
