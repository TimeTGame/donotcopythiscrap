import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sharix_mobile/src/core/providers/core_providers.dart';
import 'package:sharix_mobile/src/location/data/location_providers.dart';
import 'package:sharix_mobile/src/messaging/data/messaging_controller.dart';
import 'package:sharix_mobile/src/messaging/models/order_action_models.dart';
import 'package:sharix_mobile/src/orders/models/order_models.dart';
import 'package:sharix_mobile/src/orders/presentation/order_providers.dart';

final orderActionSubmissionProvider = Provider<OrderActionSubmission>(
  OrderActionSubmission.new,
);

class OrderActionRequestUnavailableException implements Exception {
  const OrderActionRequestUnavailableException();
}

class OrderActionSubmission {
  OrderActionSubmission(this.ref);

  final Ref ref;

  Future<String> submit(
    OrderModel order,
    String action, {
    OrderActionRequest? request,
  }) async {
    final normalized = action.trim().toLowerCase().replaceAll('-', '_');
    OrderAction? descriptor;
    for (final candidate in order.actions) {
      if (candidate.code.trim().toLowerCase().replaceAll('-', '_') ==
          normalized) {
        descriptor = candidate;
        break;
      }
    }
    GeoPoint? location;
    if (descriptor?.requiresLocation == true ||
        const {'prepare', 'start', 'finish'}.contains(normalized)) {
      location = await ref.read(locationServiceProvider).current();
    }

    if (descriptor?.transport == 'order_action') {
      final result = await ref
          .read(ordersRepositoryProvider)
          .performActionResult(order.id, normalized, location: location);
      _invalidate(order.id);
      return result.message;
    }

    final messaging = ref.read(messagingControllerProvider);
    if (request == null &&
        messaging.responsePendingForOrderAction(order.id, normalized)) {
      return 'Ответ уже отправлен обработчику. Ожидается изменение заказа.';
    }

    final controller = ref.read(messagingControllerProvider.notifier);
    final currentRequest =
        request ??
        messaging.requestForOrder(
          order.id,
          action: normalized,
          includeDismissed: true,
        );
    if (currentRequest != null && currentRequest.matchesOrder(order)) {
      await controller.sendOrderActionResponse(
        currentRequest,
        normalized,
        location: location,
      );
      _invalidate(order.id);
      return 'Ответ отправлен обработчику. Ожидается изменение заказа.';
    }

    if (descriptor?.transport == 'handler_intent' ||
        const {'start', 'finish', 'force_majeure'}.contains(normalized)) {
      final message = await ref
          .read(ordersRepositoryProvider)
          .submitHandlerIntent(order.id, normalized, location: location);
      _invalidate(order.id);
      return message;
    }

    final pending = await controller.waitForOrderActionRequest(
      order.id,
      normalized,
      includeDismissed: true,
    );
    if (pending == null || !pending.matchesOrder(order)) {
      _invalidate(order.id);
      throw const OrderActionRequestUnavailableException();
    }

    await controller.sendOrderActionResponse(
      pending,
      normalized,
      location: location,
    );
    _invalidate(order.id);
    return 'Ответ отправлен обработчику. Ожидается изменение заказа.';
  }

  void _invalidate(int orderId) {
    ref.invalidate(orderDetailProvider(orderId));
    ref.invalidate(additionalSpendingProvider(orderId));
    ref.invalidate(orderEventsProvider(orderId));
    ref.invalidate(ordersPageProvider);
    ref.invalidate(activeProviderOrderProvider);
    ref.invalidate(pendingClientPaymentActionOrderProvider);
  }
}
