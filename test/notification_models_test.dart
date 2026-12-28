import 'package:flutter_test/flutter_test.dart';
import 'package:sharix_mobile/src/messaging/models/messaging_models.dart';
import 'package:sharix_mobile/src/notifications/data/notification_controller.dart';
import 'package:sharix_mobile/src/notifications/models/notification_models.dart';

void main() {
  test('structured notification v1 parses and routes order entity', () {
    final notification = parseStructuredNotificationBody(
      '{'
      '"type":"notification",'
      '"version":1,'
      '"notification_id":"n-1",'
      '"event":"order.updated",'
      '"created_at":"2026-08-12T10:00:00Z",'
      '"title":"Заказ обновлён",'
      '"body":"Откройте заказ.",'
      '"severity":"info",'
      '"entity":{"type":"order","id":"42"}'
      '}',
    );

    expect(notification, isNotNull);
    expect(notification!.id, 'n-1');
    expect(notification.internalLocation, '/orders/42');
  });

  test('order stage notification deep-links to execution workspace', () {
    final notification = AppNotification.fromJson({
      'notification_id': 'stage-1',
      'event': 'order.stage.completed',
      'created_at': '2026-08-12T10:00:00Z',
      'title': 'Этап выполнен',
      'body': 'Откройте ход исполнения.',
      'entity': {'type': 'order', 'id': '42'},
    });

    expect(notification.internalLocation, '/orders/42/execution');
  });

  test('live and MAM copies deduplicate by notification id', () {
    final older = AppNotification.fromJson({
      'notification_id': 'same',
      'event': 'test',
      'created_at': '2026-08-12T10:00:00Z',
      'title': 'Old',
      'body': 'Old body',
    });
    final newer = AppNotification.fromJson({
      'notification_id': 'same',
      'event': 'test',
      'created_at': '2026-08-12T10:00:01Z',
      'title': 'New',
      'body': 'New body',
    });
    final another = AppNotification.fromJson({
      'notification_id': 'other',
      'event': 'test',
      'created_at': '2026-08-12T09:59:00Z',
      'title': 'Other',
      'body': 'Other body',
    });

    final merged = mergeAppNotifications([older], [another, newer]);
    expect(merged, hasLength(2));
    expect(merged.first.id, 'same');
    expect(merged.first.title, 'New');
  });

  test('unknown notification version is ignored but kept out of chat', () {
    const body =
        '{"type":"notification","version":2,"notification_id":"n-2",'
        '"event":"future.event","title":"Future","body":"Body"}';
    expect(parseStructuredNotificationBody(body), isNull);
    expect(isStructuredNotificationBody(body), isTrue);
  });

  test(
    'notification parser accepts safe internal action and rejects javascript',
    () {
      final internal = parseStructuredNotificationBody(
        '{"type":"notification","version":1,"notification_id":"n-3",'
        '"event":"test","title":"Test","body":"Body",'
        '"action":{"path":"/orders/51"}}',
      );
      final unsafe = parseStructuredNotificationBody(
        '{"type":"notification","version":1,"notification_id":"n-4",'
        '"event":"test","title":"Test","body":"Body",'
        '"action":{"url":"javascript:alert(1)"}}',
      );

      expect(internal?.internalLocation, '/orders/51');
      expect(unsafe?.internalLocation, isNull);
      expect(unsafe?.hasWebAction, isFalse);
    },
  );

  test('notification read state counts only unread cached items', () {
    final first = AppNotification.fromJson({
      'notification_id': 'read-1',
      'event': 'test',
      'created_at': '2026-08-12T10:00:00Z',
      'title': 'First',
      'body': 'Body',
    });
    final second = AppNotification.fromJson({
      'notification_id': 'read-2',
      'event': 'test',
      'created_at': '2026-08-12T10:01:00Z',
      'title': 'Second',
      'body': 'Body',
    });
    final state = NotificationState(
      items: [second, first],
      readIds: const {'read-1'},
    );

    expect(state.unreadCount, 1);
    expect(state.isRead('read-1'), isTrue);
    expect(state.isRead('read-2'), isFalse);
  });

  test(
    'chat message wrapper preserves source conversation and fallback time',
    () {
      final sentAt = DateTime(2026, 8, 12, 12);
      final item = notificationFromChatMessage(
        ChatMessageModel(
          id: 'message-1',
          roomJid: 'room@example.org',
          from: 'sender@example.org',
          body:
              '{"type":"notification","version":1,"notification_id":"n-5",'
              '"event":"test","title":"Test","body":"Body"}',
          sentAt: sentAt,
          outgoing: false,
        ),
      );

      expect(item?.sourceJid, 'room@example.org');
      expect(item?.createdAt, sentAt);
    },
  );

  test('relative web action is not mistaken for a native route', () {
    final notification = AppNotification.fromJson({
      'notification_id': 'appointment-1',
      'event': 'appointment.reminder',
      'created_at': '2026-08-12T10:00:00Z',
      'title': 'Встреча',
      'body': 'Откройте запись.',
      'action': {'url': '/my/appointments/'},
    });

    expect(notification.internalLocation, isNull);
    expect(notification.hasWebAction, isTrue);
    expect(
      notification
          .resolveExternalUri('https://service.example.org')
          ?.toString(),
      'https://service.example.org/my/appointments/',
    );
  });

  test('unsafe web action scheme is rejected', () {
    final notification = AppNotification.fromJson({
      'notification_id': 'unsafe-web',
      'event': 'appointment.reminder',
      'created_at': '2026-08-12T10:00:00Z',
      'title': 'Встреча',
      'body': 'Body',
      'action': {'url': 'javascript:alert(1)'},
    });

    expect(notification.hasWebAction, isFalse);
    expect(
      notification.resolveExternalUri('https://service.example.org'),
      isNull,
    );
  });
}
