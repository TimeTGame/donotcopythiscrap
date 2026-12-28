import 'package:flutter_test/flutter_test.dart';
import 'package:sharix_mobile/src/messaging/models/order_action_models.dart';

void main() {
  test('expired fullscreen offer is recognized', () {
    final request = OrderActionRequest.fromJson({
      'event_id': 'offer:created',
      'round_id': 'round',
      'offer_id': 'instance:offer',
      'ticket_id': 1,
      'order_id': 2,
      'status': '3',
      'reply_to': 'handler@example.org',
      'required_action': 'accept',
      'alternative_action': 'decline',
      'allowed_actions': ['accept', 'decline'],
      'attempt': 1,
      'attempts_total': 1,
      'popup_policy': 'fullscreen_offer',
      'created_at':
          DateTime.now()
              .subtract(const Duration(minutes: 2))
              .toUtc()
              .toIso8601String(),
      'expires_at':
          DateTime.now()
              .subtract(const Duration(minutes: 1))
              .toUtc()
              .toIso8601String(),
      'context': const <String, dynamic>{},
    });

    expect(request.isFullscreenOffer, isTrue);
    expect(request.isExpired, isTrue);
    expect(request.identityKey, 'instance:offer');
  });
}
