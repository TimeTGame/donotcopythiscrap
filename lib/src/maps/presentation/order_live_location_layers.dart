import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:sharix_mobile/src/location/models/order_location_models.dart';
import 'package:sharix_mobile/src/orders/models/order_models.dart';

List<LiveOrderLocation> visibleOrderLiveLocations(
  OrderModel order,
  Map<OrderLocationParty, LiveOrderLocation>? source,
) {
  final values = [
    for (final location in source?.values ?? const <LiveOrderLocation>[])
      if (order.acceptsLiveLocation(location)) location,
  ];
  values.sort(
    (left, right) =>
        _partyOrder(left.party).compareTo(_partyOrder(right.party)),
  );
  return values;
}

List<LatLng> liveOrderLocationPoints(Iterable<LiveOrderLocation> locations) => [
  for (final location in locations)
    LatLng(location.latitude, location.longitude),
];

CircleLayer<Object>? orderLocationCircleLayer(
  BuildContext context,
  Iterable<LiveOrderLocation> locations,
) {
  final circles = <CircleMarker<Object>>[
    for (final location in locations)
      if (location.isApproximate && (location.radiusMeters ?? 0) > 0)
        CircleMarker<Object>(
          point: LatLng(location.latitude, location.longitude),
          radius: location.radiusMeters!,
          useRadiusInMeter: true,
          color: _partyColor(context, location.party).withValues(alpha: 0.14),
          borderColor: _partyColor(context, location.party),
          borderStrokeWidth: 2,
        ),
  ];
  return circles.isEmpty ? null : CircleLayer<Object>(circles: circles);
}

List<Marker> orderLocationMarkers(
  BuildContext context,
  Iterable<LiveOrderLocation> locations,
) => [
  for (final location in locations)
    Marker(
      point: LatLng(location.latitude, location.longitude),
      width: 58,
      height: 58,
      child: Tooltip(
        message: liveOrderLocationLabel(location),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: _partyColor(context, location.party).withValues(alpha: 0.18),
            shape: BoxShape.circle,
            border: Border.all(
              color: _partyColor(context, location.party),
              width: 2,
            ),
          ),
          child: Icon(
            _partyIcon(location.party),
            color: _partyColor(context, location.party),
            size: 30,
          ),
        ),
      ),
    ),
];

String liveOrderLocationLabel(LiveOrderLocation location) {
  final local = location.recordedAt.toLocal();
  String two(int value) => value.toString().padLeft(2, '0');
  final time = '${two(local.hour)}:${two(local.minute)}';
  final precision =
      location.isApproximate
          ? 'примерно, радиус ${location.radiusMeters?.round() ?? 0} м'
          : 'точно';
  return '${location.party.title}: $precision, обновлено $time';
}

Color _partyColor(BuildContext context, OrderLocationParty party) {
  final scheme = Theme.of(context).colorScheme;
  return switch (party) {
    OrderLocationParty.provider => scheme.primary,
    OrderLocationParty.client => scheme.secondary,
    OrderLocationParty.receiver => scheme.tertiary,
  };
}

IconData _partyIcon(OrderLocationParty party) => switch (party) {
  OrderLocationParty.provider => Icons.navigation,
  OrderLocationParty.client => Icons.person_pin_circle_outlined,
  OrderLocationParty.receiver => Icons.location_on_outlined,
};

int _partyOrder(OrderLocationParty party) => switch (party) {
  OrderLocationParty.provider => 0,
  OrderLocationParty.client => 1,
  OrderLocationParty.receiver => 2,
};
