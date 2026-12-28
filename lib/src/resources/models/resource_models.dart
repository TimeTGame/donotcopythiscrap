import 'package:sharix_mobile/src/core/utils/json.dart';
import 'package:sharix_mobile/src/location/models/address_models.dart';

class MobileResourceSummary {
  const MobileResourceSummary({
    required this.id,
    required this.title,
    required this.resourceType,
    required this.resourceTypeTitle,
    required this.status,
    required this.statusTitle,
    required this.companyId,
    required this.companyTitle,
    required this.ownerTitle,
    required this.accessLabel,
    required this.isOwned,
    required this.canEdit,
    required this.address,
    required this.location,
  });

  factory MobileResourceSummary.fromJson(Object? source) {
    final json = jsonMap(source);
    final company = jsonMap(json['company']);
    final owner = jsonMap(json['owner']);
    final location = jsonMap(json['location']);
    final latitude = jsonDoubleOrNull(location['latitude']);
    final longitude = jsonDoubleOrNull(location['longitude']);
    return MobileResourceSummary(
      id: jsonInt(json['id']),
      title: jsonString(json['title'], 'Ресурс'),
      resourceType: jsonString(json['resource_type']),
      resourceTypeTitle: jsonString(json['resource_type_title']),
      status: jsonString(json['status']),
      statusTitle: jsonString(json['status_title']),
      companyId: jsonInt(company['id']),
      companyTitle: jsonString(company['title']),
      ownerTitle: jsonString(owner['title']),
      accessLabel: jsonString(json['access_label']),
      isOwned: jsonBool(json['is_owned']),
      canEdit: jsonBool(json['can_edit']),
      address: jsonString(json['address']),
      location:
          latitude == null || longitude == null
              ? null
              : AddressPoint(latitude: latitude, longitude: longitude),
    );
  }

  final int id;
  final String title;
  final String resourceType;
  final String resourceTypeTitle;
  final String status;
  final String statusTitle;
  final int companyId;
  final String companyTitle;
  final String ownerTitle;
  final String accessLabel;
  final bool isOwned;
  final bool canEdit;
  final String address;
  final AddressPoint? location;
}

class MobileResourcesPayload {
  const MobileResourcesPayload({
    required this.available,
    required this.canCreate,
    required this.reason,
    required this.owned,
    required this.shared,
  });

  factory MobileResourcesPayload.fromJson(Object? source) {
    final json = jsonMap(source);
    return MobileResourcesPayload(
      available: jsonBool(json['available']),
      canCreate: jsonBool(json['can_create']),
      reason: jsonString(json['reason']),
      owned: [
        for (final item in jsonList(json['owned']))
          MobileResourceSummary.fromJson(item),
      ],
      shared: [
        for (final item in jsonList(json['shared']))
          MobileResourceSummary.fromJson(item),
      ],
    );
  }

  final bool available;
  final bool canCreate;
  final String reason;
  final List<MobileResourceSummary> owned;
  final List<MobileResourceSummary> shared;
}

class ResourceChoice {
  const ResourceChoice(this.value, this.label);
  factory ResourceChoice.fromJson(Object? source) {
    final json = jsonMap(source);
    return ResourceChoice(
      firstNonEmpty([json['id'], json['code'], json['value']]) ?? '',
      firstNonEmpty([json['title'], json['label'], json['name']]) ?? '',
    );
  }
  final String value;
  final String label;
}
