import 'package:sharix_mobile/src/config/build_profile.dart';
import 'package:sharix_mobile/src/core/models/mobile_models.dart';
import 'package:sharix_mobile/src/core/utils/json.dart';
import 'package:sharix_mobile/src/location/models/address_models.dart';

bool customerOrderSettingsAvailable({
  required BuildProfile profile,
  required MobileManifest? manifest,
  required MobileBootstrap? bootstrap,
}) =>
    profile.features.customer &&
    profile.application.topology.supportsCustomer &&
    manifest?.features['customer_order_settings'] == true &&
    bootstrap?.canUseCustomer == true &&
    bootstrap?.customerOrderSettingsCapability == true;

class FrequentAddress {
  const FrequentAddress({
    required this.id,
    required this.title,
    required this.address,
    required this.location,
  });

  factory FrequentAddress.fromJson(Map<String, dynamic> json) =>
      FrequentAddress(
        id: jsonInt(json['id']),
        title: jsonString(json['title']),
        address: jsonString(json['address']),
        location:
            jsonMap(json['location']).isEmpty
                ? null
                : AddressPoint.fromJson(jsonMap(json['location'])),
      );

  final int id;
  final String title;
  final String address;
  final AddressPoint? location;

  AddressSelection? toAddressSelection() {
    final point = location;
    if (point == null) return null;
    return AddressSelection(
      label: address.isEmpty ? point.coordinates : address,
      point: point,
    );
  }
}

class FrequentAddressesPayload {
  const FrequentAddressesPayload({required this.enabled, required this.items});

  factory FrequentAddressesPayload.fromJson(Map<String, dynamic> json) =>
      FrequentAddressesPayload(
        enabled: jsonBool(json['enabled']),
        items: [
          for (final item in jsonList(json['items']))
            FrequentAddress.fromJson(jsonMap(item)),
        ],
      );

  final bool enabled;
  final List<FrequentAddress> items;
}

class CustomerSettingsServiceOption {
  const CustomerSettingsServiceOption({required this.id, required this.title});

  factory CustomerSettingsServiceOption.fromJson(Map<String, dynamic> json) =>
      CustomerSettingsServiceOption(
        id: jsonInt(json['id']),
        title: jsonString(json['title'], 'Тариф'),
      );

  final int id;
  final String title;
}

class PreferredProviderSummary {
  const PreferredProviderSummary({
    required this.id,
    required this.title,
    required this.companyTitle,
    required this.serviceId,
    required this.active,
  });

  factory PreferredProviderSummary.fromJson(Map<String, dynamic> json) =>
      PreferredProviderSummary(
        id: jsonInt(json['id']),
        title: jsonString(json['title'], 'Исполнитель'),
        companyTitle: jsonString(json['company_title']),
        serviceId: jsonInt(json['service_id']),
        active: jsonBool(json['active']),
      );

  final int id;
  final String title;
  final String companyTitle;
  final int serviceId;
  final bool active;
}

class PreferredProviderPreference {
  const PreferredProviderPreference({
    required this.id,
    required this.serviceId,
    required this.providerId,
    required this.position,
    required this.service,
    required this.provider,
  });

  factory PreferredProviderPreference.fromJson(Map<String, dynamic> json) =>
      PreferredProviderPreference(
        id: jsonInt(json['id']),
        serviceId: jsonInt(json['service_id']),
        providerId: jsonInt(json['provider_id']),
        position: jsonInt(json['position']),
        service: CustomerSettingsServiceOption.fromJson(
          jsonMap(json['service']),
        ),
        provider: PreferredProviderSummary.fromJson(jsonMap(json['provider'])),
      );

  final int id;
  final int serviceId;
  final int providerId;
  final int position;
  final CustomerSettingsServiceOption service;
  final PreferredProviderSummary provider;
}

class PreferredProvidersPayload {
  const PreferredProvidersPayload({
    required this.enabled,
    required this.limit,
    required this.selectedServiceId,
    required this.services,
    required this.items,
    required this.availableProviders,
  });

  factory PreferredProvidersPayload.fromJson(Map<String, dynamic> json) =>
      PreferredProvidersPayload(
        enabled: jsonBool(json['enabled']),
        limit: jsonInt(json['limit']),
        selectedServiceId:
            json['selected_service_id'] == null
                ? null
                : jsonInt(json['selected_service_id']),
        services: [
          for (final item in jsonList(json['services']))
            CustomerSettingsServiceOption.fromJson(jsonMap(item)),
        ],
        items: [
          for (final item in jsonList(json['items']))
            PreferredProviderPreference.fromJson(jsonMap(item)),
        ],
        availableProviders: [
          for (final item in jsonList(json['available_providers']))
            PreferredProviderSummary.fromJson(jsonMap(item)),
        ],
      );

  final bool enabled;
  final int limit;
  final int? selectedServiceId;
  final List<CustomerSettingsServiceOption> services;
  final List<PreferredProviderPreference> items;
  final List<PreferredProviderSummary> availableProviders;

  List<CustomerSettingsServiceOption> get serviceChoices {
    final byId = <int, CustomerSettingsServiceOption>{
      for (final item in services) item.id: item,
    };
    for (final item in items) {
      byId.putIfAbsent(item.service.id, () => item.service);
    }
    return byId.values.toList();
  }
}
