import 'package:sharix_mobile/src/core/utils/json.dart';

enum OrderLocationParty { provider, client, receiver }

enum OrderLocationPrecision { approximate, precise }

OrderLocationParty? orderLocationPartyFromCode(Object? value) {
  return switch (jsonString(value).trim().toLowerCase()) {
    'provider' => OrderLocationParty.provider,
    'client' => OrderLocationParty.client,
    'receiver' => OrderLocationParty.receiver,
    _ => null,
  };
}

OrderLocationPrecision? orderLocationPrecisionFromCode(Object? value) {
  return switch (jsonString(value).trim().toLowerCase()) {
    'approximate' => OrderLocationPrecision.approximate,
    'precise' => OrderLocationPrecision.precise,
    _ => null,
  };
}

extension OrderLocationPartyText on OrderLocationParty {
  String get code => name;

  String get title => switch (this) {
    OrderLocationParty.provider => 'Исполнитель',
    OrderLocationParty.client => 'Клиент',
    OrderLocationParty.receiver => 'Получатель',
  };
}

extension OrderLocationPrecisionText on OrderLocationPrecision {
  String get code => name;

  String get title => switch (this) {
    OrderLocationPrecision.approximate => 'Приблизительная позиция',
    OrderLocationPrecision.precise => 'Точная позиция',
  };
}

class LiveOrderLocation {
  const LiveOrderLocation({
    required this.orderId,
    required this.party,
    required this.precision,
    required this.latitude,
    required this.longitude,
    required this.recordedAt,
    required this.expiresAt,
    required this.eventId,
    required this.senderUserId,
    required this.senderUid,
    this.accuracyMeters,
    this.radiusMeters,
  });

  factory LiveOrderLocation.fromJson(Map<String, dynamic> json) {
    final party = orderLocationPartyFromCode(json['sender_role']);
    final precision = orderLocationPrecisionFromCode(json['precision']);
    final recordedAt = jsonDate(json['recorded_at']);
    final expiresAt = jsonDate(json['expires_at']);
    if (party == null ||
        precision == null ||
        recordedAt == null ||
        expiresAt == null) {
      throw const FormatException('Invalid order location metadata');
    }
    final latitude = jsonDoubleOrNull(json['latitude']);
    final longitude = jsonDoubleOrNull(json['longitude']);
    if (latitude == null ||
        longitude == null ||
        latitude < -90 ||
        latitude > 90 ||
        longitude < -180 ||
        longitude > 180) {
      throw const FormatException('Invalid order location coordinates');
    }
    return LiveOrderLocation(
      orderId: jsonInt(json['order_id']),
      party: party,
      precision: precision,
      latitude: latitude,
      longitude: longitude,
      accuracyMeters: jsonDoubleOrNull(
        json['accuracy_meters'] ?? json['accuracy'],
      ),
      radiusMeters: jsonDoubleOrNull(json['radius_meters']),
      recordedAt: recordedAt,
      expiresAt: expiresAt,
      eventId: jsonString(json['event_id']),
      senderUserId: jsonInt(json['sender_user_id']),
      senderUid: jsonString(json['sender_uid']),
    );
  }

  final int orderId;
  final OrderLocationParty party;
  final OrderLocationPrecision precision;
  final double latitude;
  final double longitude;
  final double? accuracyMeters;
  final double? radiusMeters;
  final DateTime recordedAt;
  final DateTime expiresAt;
  final String eventId;
  final int senderUserId;
  final String senderUid;

  bool get isExpired => !expiresAt.isAfter(DateTime.now());
  bool get isApproximate => precision == OrderLocationPrecision.approximate;
}

class OrderLocationSharingStatus {
  const OrderLocationSharingStatus({
    required this.party,
    required this.enabled,
    required this.active,
    required this.working,
    required this.precision,
    required this.message,
  });

  final OrderLocationParty party;
  final bool enabled;
  final bool active;
  final bool working;
  final OrderLocationPrecision? precision;
  final String message;

  OrderLocationSharingStatus copyWith({
    bool? enabled,
    bool? active,
    bool? working,
    OrderLocationPrecision? precision,
    bool clearPrecision = false,
    String? message,
  }) {
    return OrderLocationSharingStatus(
      party: party,
      enabled: enabled ?? this.enabled,
      active: active ?? this.active,
      working: working ?? this.working,
      precision: clearPrecision ? null : precision ?? this.precision,
      message: message ?? this.message,
    );
  }
}
