import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sharix_mobile/src/core/providers/core_providers.dart';
import 'package:sharix_mobile/src/messaging/data/support_repository.dart';
import 'package:sharix_mobile/src/messaging/models/support_models.dart';

final supportRepositoryProvider = Provider<SupportRepository>(
  (ref) => SupportRepository(ref.watch(apiClientProvider)),
);

final supportConversationsProvider =
    FutureProvider.autoDispose<SupportConversationsPayload>(
      (ref) => ref.watch(supportRepositoryProvider).conversations(),
    );

final orderSupportRoomsProvider = FutureProvider.autoDispose
    .family<List<SupportConversation>, int>((ref, orderId) async {
      final payload =
          await ref.watch(supportRepositoryProvider).conversations();
      return payload.roomsForOrder(orderId);
    });

final orderChannelsProvider = FutureProvider.autoDispose
    .family<List<SupportConversation>, int>((ref, orderId) async {
      final payload =
          await ref.watch(supportRepositoryProvider).conversations();
      return payload.orderChannelsForOrder(orderId);
    });
