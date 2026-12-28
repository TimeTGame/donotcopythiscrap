import 'package:flutter_test/flutter_test.dart';
import 'package:sharix_mobile/src/push/data/push_service.dart';

void main() {
  test('FCM and APNs offer hints never link directly to an order', () {
    const offer = {'event': 'order.offer', 'deep_link': 'sharix://orders/42'};
    for (final data in [offer, {'sharix': offer}]) {
      expect(PushService.routeFromPayload(data), '/orders/available');
    }
  });

  test('normalizes ShariX deep link into GoRouter path', () {
    expect(
      PushService.routeFromPayload(const {
        'sharix': {'deep_link': 'sharix://orders/42'},
      }),
      '/orders/42',
    );
  });

  test('keeps an ordinary application route', () {
    expect(
      PushService.routeFromPayload(const {'route': '/orders/42'}),
      '/orders/42',
    );
  });

  test('returns null when routing data is absent', () {
    expect(PushService.routeFromPayload(const {'event_id': 'e1'}), isNull);
  });
}
