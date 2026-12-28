import 'package:flutter_test/flutter_test.dart';
import 'package:sharix_mobile/src/location/models/address_models.dart';
import 'package:sharix_mobile/src/maps/data/map_models.dart';
import 'package:sharix_mobile/src/orders/models/order_creation_prefill.dart';

void main() {
  test('service prefill also locks the dependent category', () {
    const prefill = CreateOrderPrefill(serviceId: 11);

    expect(prefill.categoryLocked, isTrue);
    expect(prefill.serviceLocked, isTrue);
    expect(prefill.providerLocked, isFalse);
  });

  test('explicit route and schedule fields are locked independently', () {
    final prefill = CreateOrderPrefill(
      addressStart: 'Начало',
      locationStart: const AddressPoint(latitude: 55.7, longitude: 37.6),
      addressFinish: 'Завершение',
      locationFinish: const AddressPoint(latitude: 55.8, longitude: 37.7),
      timeStart: DateTime(2026, 8, 5, 12),
    );

    expect(prefill.startLocked, isTrue);
    expect(prefill.finishLocked, isTrue);
    expect(prefill.scheduleModeLocked, isTrue);
    expect(prefill.startTimeLocked, isTrue);
    expect(prefill.finishTimeLocked, isFalse);
  });

  test('map order prefill keeps both route points', () {
    final prefill = MapOrderPrefill.fromJson({
      'provider_id': 20,
      'service_id': 11,
      'service_category_id': 1,
      'resource_id': 501,
      'address_start': 'Начало',
      'location_start': {'latitude': 55.7, 'longitude': 37.6},
      'address_finish_predicted': 'Завершение',
      'location_finish_predicted': {'latitude': 55.8, 'longitude': 37.7},
    });

    expect(prefill.addressStart, 'Начало');
    expect(prefill.locationStart?.latitude, 55.7);
    expect(prefill.addressFinish, 'Завершение');
    expect(prefill.locationFinish?.longitude, 37.7);
    expect(prefill.resourceId, 501);
  });
}
