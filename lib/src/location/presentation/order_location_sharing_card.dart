import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sharix_mobile/src/auth/data/session_controller.dart';
import 'package:sharix_mobile/src/location/data/order_location_controller.dart';
import 'package:sharix_mobile/src/location/models/order_location_models.dart';
import 'package:sharix_mobile/src/orders/models/order_models.dart';

class OrderLocationSharingCard extends ConsumerStatefulWidget {
  const OrderLocationSharingCard({super.key, required this.order});

  final OrderModel order;

  @override
  ConsumerState<OrderLocationSharingCard> createState() =>
      _OrderLocationSharingCardState();
}

class _OrderLocationSharingCardState
    extends ConsumerState<OrderLocationSharingCard> {
  @override
  void initState() {
    super.initState();
    _scheduleSync();
  }

  @override
  void didUpdateWidget(covariant OrderLocationSharingCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.order.id != widget.order.id ||
        oldWidget.order.statusCode != widget.order.statusCode ||
        oldWidget.order.provider?.id != widget.order.provider?.id ||
        oldWidget.order.locationType != widget.order.locationType) {
      _scheduleSync();
    }
  }

  void _scheduleSync() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(
        ref
            .read(orderLocationSharingControllerProvider.notifier)
            .synchronizeOrder(widget.order)
            .catchError((_) {}),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(sessionControllerProvider).value;
    final manifest = session?.manifest;
    if (manifest?.features['order_location'] != true ||
        !widget.order.isLocationSharingActive ||
        widget.order.provider == null) {
      return const SizedBox.shrink();
    }

    final controller = ref.read(
      orderLocationSharingControllerProvider.notifier,
    );
    final party = controller.partyForOrder(widget.order);
    if (party == null) return const SizedBox.shrink();
    final status = ref.watch(
      orderLocationSharingControllerProvider.select(
        (state) => state.statusFor(widget.order.id, party),
      ),
    );
    final enabled =
        status?.enabled ??
        (party == OrderLocationParty.provider &&
            widget.order.hasDynamicLocation);
    final title =
        party == OrderLocationParty.provider
            ? (widget.order.hasDistinctReceiver
                ? 'Показывать геопозицию клиенту и получателю'
                : 'Показывать геопозицию клиенту')
            : 'Показывать геопозицию исполнителю';
    final providerTrackEnabled =
        party == OrderLocationParty.provider &&
        widget.order.hasDynamicLocation &&
        manifest?.orderLocation.track.enabled == true;
    final defaultHint =
        party == OrderLocationParty.provider && widget.order.hasDynamicLocation
            ? providerTrackEnabled
                ? 'Для динамического тарифа включено по умолчанию. Точные точки '
                    'собираются в GPX и периодически сохраняются в тикете '
                    'независимо от показа геопозиции участникам.'
                : 'Для динамического тарифа включено по умолчанию.'
            : 'Передача включается только для этого заказа.';
    final statusText = status?.message.trim() ?? '';

    return Card(
      child: SwitchListTile(
        secondary: Icon(
          status?.active == true
              ? Icons.location_on_outlined
              : Icons.location_off_outlined,
        ),
        title: Text(title),
        subtitle: Text(
          statusText.isEmpty ? defaultHint : '$statusText\n$defaultHint',
        ),
        value: enabled,
        onChanged:
            status?.working == true
                ? null
                : (value) async {
                  try {
                    await controller.setSharing(widget.order, value);
                  } catch (error) {
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(
                      context,
                    ).showSnackBar(SnackBar(content: Text(error.toString())));
                  }
                },
      ),
    );
  }
}
