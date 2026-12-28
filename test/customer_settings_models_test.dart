import 'package:flutter_test/flutter_test.dart';
import 'package:sharix_mobile/src/config/build_profile.dart';
import 'package:sharix_mobile/src/core/models/mobile_models.dart';
import 'package:sharix_mobile/src/customer_settings/models/customer_settings_models.dart';

void main() {
  test('parses frequent addresses and preferred provider payloads', () {
    final addresses = FrequentAddressesPayload.fromJson({
      'enabled': true,
      'items': [
        {
          'id': 7,
          'title': 'Дом',
          'address': 'Тверская улица, 1',
          'location': {'latitude': 55.7, 'longitude': 37.6},
        },
      ],
    });
    expect(addresses.enabled, isTrue);
    expect(addresses.items.single.location?.latitude, 55.7);
    final selection = addresses.items.single.toAddressSelection();
    expect(selection?.label, 'Тверская улица, 1');
    expect(selection?.point.longitude, 37.6);
    expect(
      const FrequentAddress(
        id: 8,
        title: 'Без точки',
        address: 'Адрес без координат',
        location: null,
      ).toAddressSelection(),
      isNull,
    );

    final providers = PreferredProvidersPayload.fromJson({
      'enabled': true,
      'limit': 5,
      'selected_service_id': 11,
      'services': [
        {'id': 11, 'title': 'Поездка'},
      ],
      'items': [
        {
          'id': 3,
          'service_id': 11,
          'provider_id': 20,
          'position': 1,
          'service': {'id': 11, 'title': 'Поездка'},
          'provider': {
            'id': 20,
            'title': 'Исполнитель',
            'company_title': 'Компания',
            'service_id': 11,
            'active': true,
          },
        },
      ],
      'available_providers': const [],
    });
    expect(providers.limit, 5);
    expect(providers.items.single.provider.active, isTrue);
    expect(providers.serviceChoices.single.id, 11);
  });

  test('customer settings require topology, manifest and capabilities', () {
    final customerProfile = BuildProfile.fromMap({
      'application': {'topology': 'customer'},
      'features': {'customer': true},
    });
    final providerProfile = BuildProfile.fromMap({
      'application': {'topology': 'provider'},
      'features': {'customer': true},
    });
    final manifest = MobileManifest.fromJson({
      'schema_version': 1,
      'service': const {},
      'branding': const {},
      'links': const {},
      'maps': const {},
      'features': {'customer_order_settings': true},
    });
    final bootstrap = MobileBootstrap.fromJson({
      'user': {'id': 1, 'username': '1001'},
      'capabilities': {
        'customer_mode': true,
        'customer_order_settings': true,
        'frequent_addresses_manage': true,
        'preferred_providers_manage': true,
      },
    });

    expect(
      customerOrderSettingsAvailable(
        profile: customerProfile,
        manifest: manifest,
        bootstrap: bootstrap,
      ),
      isTrue,
    );
    expect(
      customerOrderSettingsAvailable(
        profile: providerProfile,
        manifest: manifest,
        bootstrap: bootstrap,
      ),
      isFalse,
    );
  });
}
