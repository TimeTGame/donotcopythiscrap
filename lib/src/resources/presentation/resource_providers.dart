import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sharix_mobile/src/core/providers/core_providers.dart';
import 'package:sharix_mobile/src/resources/models/resource_models.dart';

final mobileResourcesProvider =
    FutureProvider.autoDispose<MobileResourcesPayload>(
      (ref) => ref.watch(resourcesRepositoryProvider).list(),
    );

final mobileResourceDetailProvider = FutureProvider.autoDispose
    .family<Map<String, dynamic>, int>(
      (ref, id) => ref.watch(resourcesRepositoryProvider).detail(id),
    );
