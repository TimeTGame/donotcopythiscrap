import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sharix_mobile/src/messaging/data/messaging_controller.dart';
import 'package:sharix_mobile/src/messaging/data/xmpp_gateway.dart';
import 'package:sharix_mobile/src/messaging/models/messaging_models.dart';
import 'package:sharix_mobile/src/messaging/models/support_models.dart';

class _FakeXmppGateway implements XmppGateway {
  final messagesController = StreamController<ChatMessageModel>.broadcast();
  final statesController = StreamController<String>.broadcast();
  final historyCalls = <String>[];
  final hangingHistory = <String>{};

  @override
  Stream<ChatMessageModel> get messages => messagesController.stream;

  @override
  Stream<String> get connectionStates => statesController.stream;

  @override
  Future<void> connect({
    required String uid,
    required String password,
    required RuntimeXmppConfig config,
  }) async {}

  @override
  Future<void> disconnect() async {}

  @override
  Future<void> join(String roomJid) async {}

  @override
  Future<void> requestHistory(String conversationJid) {
    historyCalls.add(conversationJid);
    if (hangingHistory.contains(conversationJid)) {
      return Completer<void>().future;
    }
    return Future<void>.value();
  }

  @override
  Future<void> requestPersonalHistory() async {
    historyCalls.add('<personal>');
  }

  @override
  Future<void> sendGroupMessage(
    String roomJid,
    String body, {
    required String id,
    required DateTime sentAt,
  }) async {}

  @override
  Future<void> sendDirectMessage(
    String userJid,
    String body, {
    required String id,
    required DateTime sentAt,
  }) async {}

  @override
  Future<void> dispose() async {
    await messagesController.close();
    await statesController.close();
  }
}

const _disabledXmpp = RuntimeXmppConfig(
  enabled: false,
  host: '',
  port: 5222,
  domain: '',
  mucDomain: '',
  requireSsl: true,
  connectionTlsMode: 'auto',
  useStreamManagement: true,
  automaticReconnection: true,
  resourcePrefix: 'test',
  roomBasePattern: 'order_{order_id}',
);

ProviderContainer _container(_FakeXmppGateway gateway) {
  return ProviderContainer(
    overrides: [
      xmppGatewayProvider.overrideWithValue(gateway),
      runtimeXmppConfigProvider.overrideWithValue(_disabledXmpp),
      xmppHistoryRequestTimeoutProvider.overrideWithValue(
        const Duration(milliseconds: 30),
      ),
      xmppHistorySettleDelayProvider.overrideWithValue(Duration.zero),
      xmppHistoryMaxSettleProvider.overrideWithValue(Duration.zero),
    ],
  );
}

SupportConversation _conversation(String jid) => SupportConversation(
  id: jid,
  kind: SupportConversationKind.direct,
  jid: jid,
  name: jid,
  title: jid,
  source: 'test',
  conversationType: 'chat',
  canSend: true,
);

void main() {
  test('force refresh performs a new MAM request', () async {
    final gateway = _FakeXmppGateway();
    final container = _container(gateway);
    addTearDown(() async {
      container.dispose();
      await gateway.dispose();
    });
    final controller = container.read(messagingControllerProvider.notifier);

    await controller.requestHistory('room@example.org');
    await controller.requestHistory('room@example.org');
    expect(gateway.historyCalls, ['room@example.org']);

    await controller.requestHistory('room@example.org', force: true);
    expect(gateway.historyCalls, ['room@example.org', 'room@example.org']);
  });

  test('conversation list preparation does not preload MAM history', () async {
    final gateway =
        _FakeXmppGateway()..hangingHistory.add('broken@example.org');
    final container = _container(gateway);
    addTearDown(() async {
      container.dispose();
      await gateway.dispose();
    });
    final controller = container.read(messagingControllerProvider.notifier);

    await controller.prepareConversations([
      _conversation('broken@example.org'),
      _conversation('working@example.org'),
    ]);

    expect(gateway.historyCalls, isEmpty);
    expect(
      container
          .read(messagingControllerProvider)
          .historyFor('broken@example.org')
          .phase,
      ConversationHistoryPhase.idle,
    );
    expect(
      container
          .read(messagingControllerProvider)
          .historyFor('working@example.org')
          .phase,
      ConversationHistoryPhase.idle,
    );
  });

  test(
    'provider active technical event is exposed as an activation signal',
    () async {
      final gateway = _FakeXmppGateway();
      final container = _container(gateway);
      addTearDown(() async {
        container.dispose();
        await gateway.dispose();
      });
      container.read(messagingControllerProvider.notifier);

      gateway.messagesController.add(
        ChatMessageModel(
          id: 'active-1',
          roomJid: 'order_open_50_events@chat.example.org',
          from: 'order_open_50_events@chat.example.org/backend',
          senderJid: 'order_open_50_events@chat.example.org/backend',
          body:
              '{"event":"order.provider.active","event_id":"event-50","order_id":50,"active_mode":true}',
          sentAt: DateTime(2026, 8, 7, 20),
          outgoing: false,
        ),
      );
      await Future<void>.delayed(Duration.zero);

      final signal =
          container.read(messagingControllerProvider).providerActiveSignal;
      expect(signal?.event, 'order.provider.active');
      expect(signal?.orderId, 50);
      expect(signal?.payload['event_id'], 'event-50');
    },
  );

  test(
    'archived order protocol does not recreate live action requests',
    () async {
      final gateway = _FakeXmppGateway();
      final container = _container(gateway);
      addTearDown(() async {
        container.dispose();
        await gateway.dispose();
      });
      container.read(messagingControllerProvider.notifier);
      const body =
          '{"event":"order.action.required","event_id":"request-1",'
          '"round_id":"round-1","ticket_id":10,"order_id":20,'
          '"status":"PRE_START","handler_jid":"handler@example.org",'
          '"required_action":"start","allowed_actions":["start"],'
          '"popup_policy":"active_order"}';

      gateway.messagesController.add(
        ChatMessageModel(
          id: 'mam-request',
          roomJid: 'handler@example.org',
          from: 'handler@example.org',
          body: body,
          sentAt: DateTime.now(),
          outgoing: false,
          archived: true,
        ),
      );
      await Future<void>.delayed(Duration.zero);
      expect(
        container.read(messagingControllerProvider).actionRequests,
        isEmpty,
      );

      gateway.messagesController.add(
        ChatMessageModel(
          id: 'live-request',
          roomJid: 'handler@example.org',
          from: 'handler@example.org',
          body: body.replaceFirst('request-1', 'request-2'),
          sentAt: DateTime.now(),
          outgoing: false,
        ),
      );
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);
      expect(
        container.read(messagingControllerProvider).actionRequests,
        hasLength(1),
      );
    },
  );
}
