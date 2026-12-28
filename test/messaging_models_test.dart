import 'package:flutter_test/flutter_test.dart';
import 'package:sharix_mobile/generated/l10n/app_localizations_ru.dart';
import 'package:sharix_mobile/src/messaging/models/messaging_models.dart';
import 'package:sharix_mobile/src/messaging/models/order_action_models.dart';
import 'package:sharix_mobile/src/messaging/models/support_models.dart';
import 'package:sharix_mobile/src/orders/presentation/order_action_labels.dart';

ChatMessageModel _message({
  required String id,
  required DateTime sentAt,
  bool archived = false,
  ChatMessageDeliveryState deliveryState = ChatMessageDeliveryState.sent,
}) {
  return ChatMessageModel(
    id: id,
    roomJid: 'room@example.org',
    from: 'me@example.org',
    senderJid: 'me@example.org',
    body: 'hello',
    sentAt: sentAt,
    outgoing: true,
    archived: archived,
    deliveryState: deliveryState,
  );
}

void main() {
  test('order action labels are shared across handler presentations', () {
    final l10n = AppLocalizationsRu();
    expect(orderActionLabel(l10n, 'accept'), 'Принять');
    expect(orderActionLabel(l10n, 'force-majeure'), 'Сообщить о проблеме');
    expect(orderActionLabel(l10n, 'unknown'), 'Подтвердить');
  });

  test('order action due time does not expire an otherwise open request', () {
    final request = OrderActionRequest.fromJson({
      'event_id': 'event-1',
      'round_id': 'round-1',
      'ticket_id': 10,
      'order_id': 20,
      'status': 'PRE_START',
      'handler_jid': 'handler@example.org',
      'required_action': 'start',
      'allowed_actions': ['start'],
      'due_at':
          DateTime.now().subtract(const Duration(minutes: 1)).toIso8601String(),
    });

    expect(request.dueAt, isNotNull);
    expect(request.expiresAt, isNull);
    expect(request.isExpired, isFalse);
  });

  test('MAM echo confirms local outgoing message instead of replacing it', () {
    final sentAt = DateTime(2026, 8, 7, 10);
    final local = _message(
      id: 'message-1',
      sentAt: sentAt,
      deliveryState: ChatMessageDeliveryState.sent,
    );
    final mam = _message(
      id: 'message-1',
      sentAt: sentAt.add(const Duration(seconds: 1)),
      archived: true,
      deliveryState: ChatMessageDeliveryState.confirmed,
    );

    expect(chatMessagesAreSame(local, mam), isTrue);
    final merged = mergeChatMessage(local, mam);
    expect(merged.archived, isTrue);
    expect(merged.outgoing, isTrue);
    expect(merged.deliveryState, ChatMessageDeliveryState.confirmed);
    expect(merged.sentAt, sentAt);
  });

  test('nearby outgoing echo can reconcile even when plugin changes id', () {
    final sentAt = DateTime(2026, 8, 7, 10);
    final local = _message(id: 'local-id', sentAt: sentAt);
    final mam = _message(
      id: 'archive-id',
      sentAt: sentAt.add(const Duration(seconds: 5)),
      archived: true,
      deliveryState: ChatMessageDeliveryState.confirmed,
    );

    expect(chatMessagesAreSame(local, mam), isTrue);
  });

  test('order room contract excludes technical rooms and other orders', () {
    final payload = SupportConversationsPayload.fromJson({
      'available': true,
      'rooms': [
        {
          'id': 'client-provider',
          'kind': 'room',
          'jid': 'order_open_50_client_provider@chat.example.org',
          'title': 'Клиент и исполнитель',
          'conversation_type': 'client_provider',
          'business_id': 50,
        },
        {
          'id': 'events',
          'kind': 'room',
          'jid': 'order_open_50_events@chat.example.org',
          'title': 'events',
          'conversation_type': 'events',
          'business_id': 50,
        },
        {
          'id': 'other-order',
          'kind': 'room',
          'jid': 'order_open_51_client_provider@chat.example.org',
          'title': 'Другой заказ',
          'conversation_type': 'client_provider',
          'business_id': 51,
        },
      ],
      'conversations': [],
      'diagnostics': [],
      'order_channels': [
        {
          'id': 'order-chat',
          'kind': 'room',
          'jid': 'order_open_50_client_provider@chat.example.org',
          'title': 'Клиент и исполнитель',
          'conversation_type': 'client_provider',
          'business_id': 50,
        },
        {
          'id': 'location',
          'kind': 'auxiliary',
          'jid': 'order_open_50_order_location@chat.example.org',
          'title': 'Геопозиция заказа',
          'conversation_type': 'order_location',
          'business_id': 50,
          'can_send': false,
        },
      ],
      'warnings': [],
    });

    expect(payload.roomsForOrder(50).map((room) => room.conversationType), [
      'client_provider',
    ]);
    expect(payload.orderChannelsForOrder(50), hasLength(2));
    expect(payload.orderChannelsForOrder(50).last.isAuxiliary, isTrue);
    expect(payload.orderChannelsForOrder(50).last.isOrderLocation, isTrue);
  });
  test('order location diagnostic descriptor stays out of normal rooms', () {
    final payload = SupportConversationsPayload.fromJson({
      'available': true,
      'rooms': [],
      'conversations': [],
      'order_channels': [],
      'diagnostics': [
        {
          'id': 'diagnostic:location',
          'kind': 'direct',
          'jid': 'order_open_50_order_location@chat.example.org',
          'title': 'Геолокация заказа №50',
          'source': 'diagnostics',
          'conversation_type': 'diagnostics',
          'diagnostic_kind': 'order_location',
          'business_id': 50,
          'can_send': false,
        },
      ],
      'warnings': [],
    });

    expect(payload.rooms, isEmpty);
    expect(payload.diagnostics, hasLength(1));
    expect(payload.diagnostics.single.isOrderLocationDiagnostic, isTrue);
    expect(payload.diagnostics.single.businessId, 50);
    expect(payload.diagnostics.single.canSend, isFalse);
  });
}
