import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:sharix_mobile/src/auth/data/session_controller.dart';
import 'package:sharix_mobile/src/core/presentation/async_widgets.dart';
import 'package:sharix_mobile/src/core/providers/core_providers.dart';
import 'package:sharix_mobile/src/maps/data/runtime_map_config.dart';
import 'package:sharix_mobile/src/maps/presentation/order_live_location_layers.dart';
import 'package:sharix_mobile/src/messaging/data/messaging_controller.dart';
import 'package:sharix_mobile/src/orders/presentation/order_providers.dart';

class OrderMapScreen extends ConsumerWidget {
  const OrderMapScreen({super.key, required this.orderId});
  final int orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(buildProfileProvider);
    final manifest = ref.watch(sessionControllerProvider).value?.manifest;
    final mapConfig = RuntimeMapConfig.resolve(
      profile: profile,
      manifest: manifest,
    );
    final liveLocationMap = ref.watch(
      messagingControllerProvider.select(
        (state) => state.liveLocations[orderId],
      ),
    );
    final async = ref.watch(orderDetailProvider(orderId));
    return async.when(
      loading: () => const LoadingPane(),
      error: (error, stack) => ErrorPane(error: error),
      data: (order) {
        final start =
            order.locationStart == null
                ? null
                : LatLng(
                  order.locationStart!.latitude,
                  order.locationStart!.longitude,
                );
        final finish =
            order.locationFinish == null
                ? null
                : LatLng(
                  order.locationFinish!.latitude,
                  order.locationFinish!.longitude,
                );
        final startReal =
            order.locationStartReal == null
                ? null
                : LatLng(
                  order.locationStartReal!.latitude,
                  order.locationStartReal!.longitude,
                );
        final finishReal =
            order.locationFinishReal == null
                ? null
                : LatLng(
                  order.locationFinishReal!.latitude,
                  order.locationFinishReal!.longitude,
                );
        final live = visibleOrderLiveLocations(order, liveLocationMap);
        final livePoints = liveOrderLocationPoints(live);
        final routePoints = <LatLng>[
          if (start != null) start,
          if (finish != null) finish,
        ];
        final center =
            livePoints.firstOrNull ??
            startReal ??
            start ??
            finishReal ??
            finish ??
            LatLng(mapConfig.initialLatitude, mapConfig.initialLongitude);
        final circles = orderLocationCircleLayer(context, live);

        return Stack(
          children: [
            FlutterMap(
              options: MapOptions(
                initialCenter: center,
                initialZoom: mapConfig.initialZoom,
              ),
              children: [
                TileLayer(
                  urlTemplate: mapConfig.tileUrl,
                  userAgentPackageName: profile.identity.androidApplicationId,
                ),
                if (routePoints.length > 1)
                  PolylineLayer(
                    polylines: [
                      Polyline(
                        points: routePoints,
                        strokeWidth: 4,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ],
                  ),
                if (circles != null) circles,
                MarkerLayer(
                  markers: [
                    if (start != null)
                      Marker(
                        point: start,
                        width: 48,
                        height: 48,
                        child: const Tooltip(
                          message: 'Плановая точка начала',
                          child: Icon(Icons.trip_origin, size: 36),
                        ),
                      ),
                    if (startReal != null)
                      Marker(
                        point: startReal,
                        width: 48,
                        height: 48,
                        child: const Tooltip(
                          message: 'Фактическая точка начала',
                          child: Icon(Icons.my_location, size: 36),
                        ),
                      ),
                    if (finish != null)
                      Marker(
                        point: finish,
                        width: 48,
                        height: 48,
                        child: const Tooltip(
                          message: 'Плановая точка завершения',
                          child: Icon(Icons.flag_outlined, size: 36),
                        ),
                      ),
                    if (finishReal != null)
                      Marker(
                        point: finishReal,
                        width: 48,
                        height: 48,
                        child: const Tooltip(
                          message: 'Фактическая точка завершения',
                          child: Icon(Icons.flag, size: 36),
                        ),
                      ),
                    ...orderLocationMarkers(context, live),
                  ],
                ),
              ],
            ),
            if (live.isNotEmpty)
              Positioned(
                left: 8,
                top: 8,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 300),
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Текущая геопозиция',
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                          const SizedBox(height: 4),
                          for (final location in live)
                            Text(
                              liveOrderLocationLabel(location),
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            Positioned(
              right: 8,
              bottom: 8,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Theme.of(
                    context,
                  ).colorScheme.surface.withValues(alpha: 0.9),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(6),
                  child: Text(
                    mapConfig.attribution,
                    style: Theme.of(context).textTheme.labelSmall,
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

extension _FirstOrNull<T> on List<T> {
  T? get firstOrNull => isEmpty ? null : first;
}
