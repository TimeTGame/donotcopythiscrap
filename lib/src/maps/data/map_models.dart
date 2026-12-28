import 'package:sharix_mobile/src/core/utils/json.dart';
import 'package:sharix_mobile/src/orders/models/order_models.dart';

class MapOrderPrefill {
  const MapOrderPrefill({
    required this.providerId,
    required this.serviceId,
    required this.categoryId,
    required this.resourceId,
    required this.addressStart,
    required this.locationStart,
    required this.addressFinish,
    required this.locationFinish,
  });

  factory MapOrderPrefill.fromJson(Map<String, dynamic> json) =>
      MapOrderPrefill(
        providerId: _nullableId(json['provider_id']),
        serviceId: _nullableId(json['service_id']),
        categoryId: _nullableId(json['service_category_id']),
        resourceId: _nullableId(json['resource_id']),
        addressStart: jsonString(json['address_start']),
        locationStart: _point(json['location_start']),
        addressFinish: jsonString(
          json['address_finish_predicted'] ?? json['address_finish'],
        ),
        locationFinish: _point(
          json['location_finish_predicted'] ?? json['location_finish'],
        ),
      );

  final int? providerId;
  final int? serviceId;
  final int? categoryId;
  final int? resourceId;
  final String addressStart;
  final GeoPoint? locationStart;
  final String addressFinish;
  final GeoPoint? locationFinish;
}

class MapOrderOption {
  const MapOrderOption({
    required this.title,
    required this.subtitle,
    required this.prefill,
  });

  factory MapOrderOption.fromJson(Map<String, dynamic> json) => MapOrderOption(
    title: jsonString(json['title'], 'Создать заказ'),
    subtitle: jsonString(json['subtitle']),
    prefill: MapOrderPrefill.fromJson(jsonMap(json['prefill'])),
  );

  final String title;
  final String subtitle;
  final MapOrderPrefill prefill;
}

class MapOfferPrefill {
  const MapOfferPrefill({
    required this.serviceId,
    required this.resourceId,
    required this.companyId,
    required this.address,
    required this.location,
  });

  factory MapOfferPrefill.fromJson(Map<String, dynamic> json) =>
      MapOfferPrefill(
        serviceId: _nullableId(json['service_id']),
        resourceId: _nullableId(json['resource_id']),
        companyId: _nullableId(json['company_id']),
        address: jsonString(json['address']),
        location: _point(json['location']),
      );

  final int? serviceId;
  final int? resourceId;
  final int? companyId;
  final String address;
  final GeoPoint? location;
}

class MapAction {
  const MapAction({required this.available, required this.prefill});

  factory MapAction.fromJson(Map<String, dynamic> json) => MapAction(
    available: jsonBool(json['available']),
    prefill: MapOfferPrefill.fromJson(jsonMap(json['prefill'])),
  );

  final bool available;
  final MapOfferPrefill prefill;
}

class MapObject {
  const MapObject({
    required this.id,
    required this.kind,
    required this.title,
    required this.subtitle,
    required this.description,
    required this.address,
    required this.location,
    required this.orderOptions,
    required this.createOffer,
    required this.raw,
  });

  factory MapObject.fromJson(Map<String, dynamic> json) {
    final actions = jsonMap(json['actions']);
    return MapObject(
      id: jsonString(json['id']),
      kind: jsonString(json['kind']),
      title: jsonString(json['title'], 'Объект'),
      subtitle: jsonString(json['subtitle']),
      description: jsonString(json['description']),
      address: jsonString(json['address']),
      location:
          _point(json['location']) ?? const GeoPoint(latitude: 0, longitude: 0),
      orderOptions: [
        for (final item in jsonList(json['order_options']))
          MapOrderOption.fromJson(jsonMap(item)),
      ],
      createOffer: MapAction.fromJson(jsonMap(actions['create_offer'])),
      raw: json,
    );
  }

  final String id;
  final String kind;
  final String title;
  final String subtitle;
  final String description;
  final String address;
  final GeoPoint location;
  final List<MapOrderOption> orderOptions;
  final MapAction createOffer;
  final Map<String, dynamic> raw;

  bool get isOffer => kind == 'offer';
  bool get isResource => kind == 'resource';
}

class MapObjectGroup {
  const MapObjectGroup({
    required this.id,
    required this.location,
    required this.kinds,
    required this.objects,
  });

  factory MapObjectGroup.fromJson(Map<String, dynamic> json) => MapObjectGroup(
    id: jsonString(json['id']),
    location:
        _point(json['location']) ?? const GeoPoint(latitude: 0, longitude: 0),
    kinds: jsonList(json['kinds']).map((item) => item.toString()).toList(),
    objects: [
      for (final item in jsonList(json['objects']))
        MapObject.fromJson(jsonMap(item)),
    ],
  );

  final String id;
  final GeoPoint location;
  final List<String> kinds;
  final List<MapObject> objects;

  bool get onlyResources => kinds.length == 1 && kinds.first == 'resource';
  bool get onlyOffers => kinds.length == 1 && kinds.first == 'offer';
}

class MobileMapPayload {
  const MobileMapPayload({required this.groups});

  factory MobileMapPayload.fromJson(Map<String, dynamic> json) =>
      MobileMapPayload(
        groups: [
          for (final item in jsonList(json['groups']))
            MapObjectGroup.fromJson(jsonMap(item)),
        ],
      );

  final List<MapObjectGroup> groups;
}

GeoPoint? _point(Object? value) {
  final map = jsonMap(value);
  if (map.isEmpty) return null;
  return GeoPoint.fromJson(map);
}

int? _nullableId(Object? value) {
  final id = jsonInt(value);
  return id == 0 ? null : id;
}
