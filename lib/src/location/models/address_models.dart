import 'package:sharix_mobile/src/core/utils/json.dart';

class AddressPoint {
  const AddressPoint({required this.latitude, required this.longitude});

  factory AddressPoint.fromJson(Map<String, dynamic> json) => AddressPoint(
    latitude: jsonDoubleOrNull(json['latitude'] ?? json['lat']) ?? 0,
    longitude:
        jsonDoubleOrNull(json['longitude'] ?? json['lng'] ?? json['lon']) ?? 0,
  );

  final double latitude;
  final double longitude;

  Map<String, dynamic> toJson() => {
    'latitude': latitude,
    'longitude': longitude,
  };

  String get coordinates =>
      '${latitude.toStringAsFixed(6)}, ${longitude.toStringAsFixed(6)}';
}

class AddressSelection {
  const AddressSelection({required this.label, required this.point});

  factory AddressSelection.fromJson(Map<String, dynamic> json) =>
      AddressSelection(
        label: jsonString(json['label']),
        point: AddressPoint.fromJson(jsonMap(json['location'])),
      );

  final String label;
  final AddressPoint point;
}
