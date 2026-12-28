import 'package:flutter_test/flutter_test.dart';
import 'package:sharix_mobile/src/messaging/models/order_action_models.dart';
import 'package:sharix_mobile/src/notifications/data/attention_controller.dart';
import 'package:sharix_mobile/src/orders/presentation/order_action_style.dart';

OrderActionRequest _request({
  required String action,
  required String popupPolicy,
  String offerId = '',
}) => OrderActionRequest.fromJson({
  'event_id': 'event-$action-$popupPolicy',
  'round_id': 'round-$action',
  'offer_id': offerId,
  'ticket_id': 10,
  'order_id': 20,
  'status': 'PRE_START',
  'handler_jid': 'handler@example.org',
  'required_action': action,
  'allowed_actions': [action],
  'popup_policy': popupPolicy,
});

void main() {
  test('fullscreen provider offer gets long attention class', () {
    final request = _request(
      action: 'accept',
      popupPolicy: 'fullscreen_offer',
      offerId: 'offer-1',
    );
    expect(orderAttentionKind(request), OrderAttentionKind.offer);
  });

  test('prepare/start/finish handler prompts get short attention class', () {
    for (final action in ['prepare', 'start', 'finish']) {
      expect(
        orderAttentionKind(
          _request(action: action, popupPolicy: 'active_order'),
        ),
        OrderAttentionKind.reminder,
      );
    }
  });

  test(
    'normal progression actions are primary and destructive actions confirm',
    () {
      expect(isPrimaryOrderProgressAction('prepare'), isTrue);
      expect(isPrimaryOrderProgressAction('start'), isTrue);
      expect(isPrimaryOrderProgressAction('finish'), isTrue);
      expect(orderActionRequiresConfirmation('cancel'), isTrue);
      expect(orderActionRequiresConfirmation('decline'), isTrue);
      expect(orderActionRequiresConfirmation('start'), isFalse);
    },
  );
}
