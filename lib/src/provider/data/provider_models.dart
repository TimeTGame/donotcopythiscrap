import 'package:sharix_mobile/src/core/utils/json.dart';

class ProviderRatingSummary {
  const ProviderRatingSummary({
    required this.negativeCount,
    required this.normalCount,
    required this.positiveCount,
    required this.negativeLabel,
    required this.normalLabel,
    required this.positiveLabel,
  });

  factory ProviderRatingSummary.fromJson(Map<String, dynamic> json) {
    final negative = jsonMap(json['negative']);
    final normal = jsonMap(json['normal']);
    final positive = jsonMap(json['positive']);
    return ProviderRatingSummary(
      negativeCount: jsonInt(negative['count']),
      normalCount: jsonInt(normal['count']),
      positiveCount: jsonInt(positive['count']),
      negativeLabel: jsonString(negative['label']),
      normalLabel: jsonString(normal['label']),
      positiveLabel: jsonString(positive['label']),
    );
  }

  final int negativeCount;
  final int normalCount;
  final int positiveCount;
  final String negativeLabel;
  final String normalLabel;
  final String positiveLabel;
}

class ProviderAvailabilitySummary {
  const ProviderAvailabilitySummary({
    required this.activeOfferCount,
    required this.inactiveOfferCount,
    required this.availableOfferCount,
    required this.offlineOfferCount,
    required this.state,
    required this.available,
    required this.availabilityIsMixed,
    required this.gap,
    required this.gapIsMixed,
  });

  factory ProviderAvailabilitySummary.fromJson(Map<String, dynamic> json) =>
      ProviderAvailabilitySummary(
        activeOfferCount: jsonInt(json['active_offer_count']),
        inactiveOfferCount: jsonInt(json['inactive_offer_count']),
        availableOfferCount: jsonInt(json['available_offer_count']),
        offlineOfferCount: jsonInt(json['offline_offer_count']),
        state: jsonString(json['availability_state'], 'no_active'),
        available: jsonBool(json['available']),
        availabilityIsMixed: jsonBool(json['availability_is_mixed']),
        gap: json['gap'] == null ? null : jsonInt(json['gap']),
        gapIsMixed: jsonBool(json['gap_is_mixed']),
      );

  final int activeOfferCount;
  final int inactiveOfferCount;
  final int availableOfferCount;
  final int offlineOfferCount;
  final String state;
  final bool available;
  final bool availabilityIsMixed;
  final int? gap;
  final bool gapIsMixed;

  bool get hasActiveOffers => activeOfferCount > 0;

  String get gapLabel => gapIsMixed ? 'Разные' : '${gap ?? 0} мин';
}

class ProviderOffer {
  const ProviderOffer({
    required this.id,
    required this.title,
    required this.serviceId,
    required this.serviceTitle,
    required this.resourceTitle,
    required this.active,
    required this.activityLabel,
    required this.available,
    required this.mode,
    required this.gap,
    required this.availabilityLabel,
    required this.ratingSummary,
    required this.raw,
  });

  factory ProviderOffer.fromJson(Map<String, dynamic> json) {
    final service = jsonMap(json['service']);
    final resource = jsonMap(json['resource']);
    final activity = jsonMap(json['activity']);
    final availability = jsonMap(json['availability']);
    return ProviderOffer(
      id: jsonInt(json['id']),
      title: firstNonEmpty([json['title'], service['title']]) ?? 'Предложение',
      serviceId: jsonInt(service['id'] ?? json['service_id']),
      serviceTitle: jsonString(service['title']),
      resourceTitle: jsonString(resource['title']),
      active: jsonBool(activity['active']),
      activityLabel: jsonString(activity['label']),
      available: jsonBool(availability['available']),
      mode: jsonString(availability['mode'], 'offline'),
      gap: jsonInt(availability['gap']),
      availabilityLabel: jsonString(availability['label']),
      ratingSummary: ProviderRatingSummary.fromJson(
        jsonMap(json['rating_summary']),
      ),
      raw: json,
    );
  }

  final int id;
  final String title;
  final int serviceId;
  final String serviceTitle;
  final String resourceTitle;
  final bool active;
  final String activityLabel;
  final bool available;
  final String mode;
  final int gap;
  final String availabilityLabel;
  final ProviderRatingSummary ratingSummary;
  final Map<String, dynamic> raw;

  String get displayTitle => serviceTitle.isEmpty ? title : serviceTitle;
}

class ProviderOffersPayload {
  const ProviderOffersPayload({
    required this.summary,
    required this.active,
    required this.inactive,
  });

  factory ProviderOffersPayload.fromJson(Map<String, dynamic> json) =>
      ProviderOffersPayload(
        summary: ProviderAvailabilitySummary.fromJson(jsonMap(json['summary'])),
        active: jsonList(json['active'])
            .map((item) => ProviderOffer.fromJson(jsonMap(item)))
            .toList(growable: false),
        inactive: jsonList(json['inactive'])
            .map((item) => ProviderOffer.fromJson(jsonMap(item)))
            .toList(growable: false),
      );

  final ProviderAvailabilitySummary summary;
  final List<ProviderOffer> active;
  final List<ProviderOffer> inactive;
}

class ProviderOfferOptionItem {
  const ProviderOfferOptionItem({
    required this.id,
    required this.title,
    this.companyId,
    this.resourceType = '',
    this.locationType = '',
    this.locationTypeTitle = '',
    this.locationTypeLocked = false,
  });

  factory ProviderOfferOptionItem.fromJson(Map<String, dynamic> json) =>
      ProviderOfferOptionItem(
        id: jsonInt(json['id']),
        title: firstNonEmpty([json['title'], json['name']]) ?? '',
        companyId: _providerNullableId(json['company_id']),
        resourceType: jsonString(json['resource_type']),
        locationType: jsonString(json['location_type']),
        locationTypeTitle: jsonString(json['location_type_title']),
        locationTypeLocked: jsonBool(json['location_type_locked']),
      );

  final int id;
  final String title;
  final int? companyId;
  final String resourceType;
  final String locationType;
  final String locationTypeTitle;
  final bool locationTypeLocked;
}

class ProviderLocationTypeOption {
  const ProviderLocationTypeOption({required this.code, required this.title});

  factory ProviderLocationTypeOption.fromJson(Map<String, dynamic> json) =>
      ProviderLocationTypeOption(
        code: jsonString(json['code']),
        title: jsonString(json['title']),
      );

  final String code;
  final String title;
}

class ProviderOfferOptions {
  const ProviderOfferOptions({
    required this.available,
    required this.reason,
    required this.companies,
    required this.services,
    required this.resources,
    required this.locationTypes,
  });

  factory ProviderOfferOptions.fromJson(Map<String, dynamic> json) =>
      ProviderOfferOptions(
        available: jsonBool(json['available']),
        reason: jsonString(json['reason']),
        companies: [
          for (final item in jsonList(json['companies']))
            ProviderOfferOptionItem.fromJson(jsonMap(item)),
        ],
        services: [
          for (final item in jsonList(json['services']))
            ProviderOfferOptionItem.fromJson(jsonMap(item)),
        ],
        resources: [
          for (final item in jsonList(json['resources']))
            ProviderOfferOptionItem.fromJson(jsonMap(item)),
        ],
        locationTypes: [
          for (final item in jsonList(json['location_types']))
            ProviderLocationTypeOption.fromJson(jsonMap(item)),
        ],
      );

  final bool available;
  final String reason;
  final List<ProviderOfferOptionItem> companies;
  final List<ProviderOfferOptionItem> services;
  final List<ProviderOfferOptionItem> resources;
  final List<ProviderLocationTypeOption> locationTypes;
}

int? _providerNullableId(Object? value) {
  final id = jsonInt(value);
  return id == 0 ? null : id;
}
