import 'package:flutter_test/flutter_test.dart';
import 'package:sharix_mobile/src/orders/models/order_models.dart';

void main() {
  test('approximate order omits precise planned coordinates', () {
    const draft = CreateOrderDraft(
      serviceId: 10,
      serviceCategoryId: 20,
      title: 'Заказ',
      addressStart: 'район станции метро',
      addressFinish: 'район станции метро',
      locationIsApproximate: true,
      locationStart: GeoPoint(latitude: 55.75, longitude: 37.61),
      locationFinish: GeoPoint(latitude: 55.75, longitude: 37.61),
    );

    final payload = draft.toJson();
    expect(payload['location_is_approximate'], isTrue);
    expect(payload.containsKey('location_start'), isFalse);
    expect(payload.containsKey('location_finish_predicted'), isFalse);
    expect(payload['address_start'], 'район станции метро');
  });
}
