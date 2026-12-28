import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:sharix_mobile/src/auth/data/session_controller.dart';
import 'package:sharix_mobile/src/core/providers/core_providers.dart';
import 'package:sharix_mobile/src/location/models/order_location_models.dart';
import 'package:sharix_mobile/src/maps/data/runtime_map_config.dart';
import 'package:sharix_mobile/src/maps/presentation/order_live_location_layers.dart';
import 'package:sharix_mobile/src/orders/models/order_models.dart';

class OrderMapPreview extends ConsumerWidget {
  const OrderMapPreview({
    super.key,
    required this.order,
    required this.onOpen,
    this.liveLocations = const {},
  });

  final OrderModel order;
  final VoidCallback onOpen;
  final Map<OrderLocationParty, LiveOrderLocation> liveLocations;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(buildProfileProvider);
    final manifest = ref.watch(sessionControllerProvider).value?.manifest;
    final mapConfig = RuntimeMapConfig.resolve(
      profile: profile,
      manifest: manifest,
    );
    final staticPoints = _points(order);
    final live = visibleOrderLiveLocations(order, liveLocations);
    final allPoints = <LatLng>[
      for (final item in staticPoints) item.point,
      ...liveOrderLocationPoints(live),
    ];
    if (allPoints.isEmpty) return const SizedBox.shrink();
    final center = _center(allPoints);
    final routePoints = [
      if (order.locationStart != null)
        LatLng(order.locationStart!.latitude, order.locationStart!.longitude),
      if (order.locationFinish != null)
        LatLng(order.locationFinish!.latitude, order.locationFinish!.longitude),
    ];
    final circles = orderLocationCircleLayer(context, live);

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onOpen,
        child: SizedBox(
          height: 220,
          child: Stack(
            children: [
              Positioned.fill(
                child: IgnorePointer(
                  child: FlutterMap(
                    options: MapOptions(
                      initialCenter: center,
                      initialZoom: allPoints.length == 1 ? 15 : 12.5,
                      interactionOptions: const InteractionOptions(
                        flags: InteractiveFlag.none,
                      ),
                    ),
                    children: [
                      TileLayer(
                        urlTemplate: mapConfig.tileUrl,
                        userAgentPackageName:
                            profile.identity.androidApplicationId,
                      ),
                      if (routePoints.length > 1)
                        PolylineLayer(
                          polylines: [
                            Polyline(
                              points: routePoints,
                              strokeWidth: 3,
                              color: Theme.of(context).colorScheme.primary,
                            ),
                          ],
                        ),
                      if (circles != null) circles,
                      MarkerLayer(
                        markers: [
                          for (final item in staticPoints)
                            Marker(
                              point: item.point,
                              width: 46,
                              height: 46,
                              child: Tooltip(
                                message: item.label,
                                child: Icon(item.icon, size: 34),
                              ),
                            ),
                          ...orderLocationMarkers(context, live),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              Positioned(
                left: 12,
                top: 12,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: Theme.of(
                      context,
                    ).colorScheme.surface.withValues(alpha: 0.92),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    child: Text(live.isEmpty ? 'Точки заказа' : 'Карта заказа'),
                  ),
                ),
              ),
              Positioned(
                left: 12,
                bottom: 12,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: Theme.of(
                      context,
                    ).colorScheme.surface.withValues(alpha: 0.92),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 4,
                    ),
                    child: Text(
                      mapConfig.attribution,
                      style: Theme.of(context).textTheme.labelSmall,
                    ),
                  ),
                ),
              ),
              Positioned(
                right: 12,
                bottom: 12,
                child: FilledButton.tonalIcon(
                  onPressed: onOpen,
                  icon: const Icon(Icons.open_in_full),
                  label: const Text('Открыть карту'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MapPoint {
  const _MapPoint(this.point, this.label, this.icon);
  final LatLng point;
  final String label;
  final IconData icon;
}

List<_MapPoint> _points(OrderModel order) => [
  if (order.locationStart != null)
    _MapPoint(
      LatLng(order.locationStart!.latitude, order.locationStart!.longitude),
      'Плановая точка начала',
      Icons.trip_origin,
    ),
  if (order.locationStartReal != null)
    _MapPoint(
      LatLng(
        order.locationStartReal!.latitude,
        order.locationStartReal!.longitude,
      ),
      'Фактическая точка начала',
      Icons.my_location,
    ),
  if (order.locationFinish != null)
    _MapPoint(
      LatLng(order.locationFinish!.latitude, order.locationFinish!.longitude),
      'Плановая точка завершения',
      Icons.flag_outlined,
    ),
  if (order.locationFinishReal != null)
    _MapPoint(
      LatLng(
        order.locationFinishReal!.latitude,
        order.locationFinishReal!.longitude,
      ),
      'Фактическая точка завершения',
      Icons.flag,
    ),
];

LatLng _center(List<LatLng> points) {
  var latitude = 0.0;
  var longitude = 0.0;
  for (final point in points) {
    latitude += point.latitude;
    longitude += point.longitude;
  }
  return LatLng(latitude / points.length, longitude / points.length);
}
