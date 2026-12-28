import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sharix_mobile/src/auth/data/session_controller.dart';
import 'package:sharix_mobile/src/core/models/api_page.dart';
import 'package:sharix_mobile/src/core/providers/core_providers.dart';
import 'package:sharix_mobile/src/orders/models/additional_spending_models.dart';
import 'package:sharix_mobile/src/orders/models/order_models.dart';
import 'package:sharix_mobile/src/orders/models/order_execution_models.dart';

final ordersPageProvider = FutureProvider.autoDispose
    .family<ApiPage<OrderModel>, String>(
      (ref, scope) => ref.watch(ordersRepositoryProvider).list(scope),
    );

final orderDetailProvider = FutureProvider.autoDispose.family<OrderModel, int>(
  (ref, id) => ref.watch(ordersRepositoryProvider).detail(id),
);

final orderEventsProvider = FutureProvider.autoDispose
    .family<List<OrderEvent>, int>(
      (ref, id) => ref.watch(ordersRepositoryProvider).events(id),
    );

final orderExecutionProvider = FutureProvider.autoDispose
    .family<OrderExecutionSnapshot, int>(
      (ref, id) => ref.watch(ordersRepositoryProvider).execution(id),
    );

// Compatibility provider for the legacy exclusive active-order shell mode.
// When the Service allows concurrency, server-side matching/actions decide
// whether another Order is permitted and the mobile shell must stay navigable.
final activeProviderOrderProvider = FutureProvider<OrderModel?>((ref) async {
  final page = await ref
      .watch(ordersRepositoryProvider)
      .list('provider_assigned');
  final active =
      page.results
          .where((order) => order.usesExclusiveActiveOrderShell)
          .toList()
        ..sort((left, right) {
          final leftTime = left.updatedAt ?? left.createdAt ?? DateTime(1970);
          final rightTime =
              right.updatedAt ?? right.createdAt ?? DateTime(1970);
          return rightTime.compareTo(leftTime);
        });
  return active.isEmpty ? null : active.first;
});

final pendingClientPaymentActionOrderProvider = FutureProvider<OrderModel?>((
  ref,
) async {
  final bootstrap = ref.watch(sessionControllerProvider).value?.bootstrap;
  if (bootstrap == null || !bootstrap.canUseCustomer) return null;

  final page = await ref.watch(ordersRepositoryProvider).list('client_current');
  final userId = bootstrap.user.id;
  final username = bootstrap.user.username;
  final pending =
      page.results
          .where(
            (order) =>
                !order.isFinished &&
                order.requiresCardBinding &&
                order.isClientUser(userId, username),
          )
          .toList()
        ..sort((left, right) {
          final leftTime = left.updatedAt ?? left.createdAt ?? DateTime(1970);
          final rightTime =
              right.updatedAt ?? right.createdAt ?? DateTime(1970);
          return rightTime.compareTo(leftTime);
        });
  return pending.isEmpty ? null : pending.first;
});

final additionalSpendingProvider = FutureProvider.autoDispose
    .family<AdditionalSpendingSnapshot, int>(
      (ref, id) => ref.watch(ordersRepositoryProvider).additionalSpending(id),
    );
