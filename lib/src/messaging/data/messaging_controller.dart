import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sharix_mobile/src/auth/data/session_controller.dart';
import 'package:sharix_mobile/src/core/providers/core_providers.dart';
import 'package:sharix_mobile/src/location/models/order_location_models.dart';
import 'package:sharix_mobile/src/messaging/data/xmpp_gateway.dart';
import 'package:sharix_mobile/src/messaging/models/messaging_models.dart';
import 'package:sharix_mobile/src/messaging/models/order_action_models.dart';
import 'package:sharix_mobile/src/messaging/models/support_models.dart';
import 'package:sharix_mobile/src/orders/models/order_models.dart';
import 'package:sharix_mobile/src/orders/presentation/order_providers.dart';
import 'package:uuid/uuid.dart';

final runtimeXmppConfigProvider = Provider<RuntimeXmppConfig>((ref) {
  final profile = ref.watch(buildProfileProvider);
  final session = ref.watch(sessionControllerProvider).value;
  return RuntimeXmppConfig.fromSession(
    profile: profile,
    manifest: session?.manifest,
    bootstrap: session?.bootstrap,
  );
});

final xmppGatewayProvider = Provider<XmppGateway>((ref) {
  final profile = ref.watch(buildProfileProvider);
  final gateway =
      profile.development.mockApi
          ? MockXmppGateway()
          : NativeXmppGateway(diagnostics: profile.development.logXmpp);
  ref.onDispose(gateway.dispose);
  return gateway;
});

final xmppHistoryRequestTimeoutProvider = Provider<Duration>(
  (ref) => const Duration(seconds: 10),
);
final xmppHistorySettleDelayProvider = Provider<Duration>(
  (ref) => const Duration(milliseconds: 600),
);
final xmppHistoryMaxSettleProvider = Provider<Duration>(
  (ref) => const Duration(seconds: 2),
);
final xmppJoinTimeoutProvider = Provider<Duration>(
  (ref) => const Duration(seconds: 8),
);
final xmppOrderActionWaitTimeoutProvider = Provider<Duration>(
  (ref) => const Duration(seconds: 2),
);

class MessagingState {
  const MessagingState({
    this.connection = 'Disconnected',
    this.messages = const [],
    this.diagnosticMessages = const [],
    this.historyStates = const {},
    this.liveLocations = const {},
    this.actionRequests = const [],
    this.responseResults = const [],
    this.providerActiveSignal,
    this.customerActionSignal,
  });

  final String connection;
  final List<ChatMessageModel> messages;
  final List<ChatMessageModel> diagnosticMessages;
  final Map<String, ConversationHistoryState> historyStates;
  final Map<int, Map<OrderLocationParty, LiveOrderLocation>> liveLocations;
  final List<OrderActionRequest> actionRequests;
  final List<OrderActionResponseResult> responseResults;
  final TechnicalOrderEvent? providerActiveSignal;
  final TechnicalOrderEvent? customerActionSignal;

  MessagingState copyWith({
    String? connection,
    List<ChatMessageModel>? messages,
    List<ChatMessageModel>? diagnosticMessages,
    Map<String, ConversationHistoryState>? historyStates,
    Map<int, Map<OrderLocationParty, LiveOrderLocation>>? liveLocations,
    List<OrderActionRequest>? actionRequests,
    List<OrderActionResponseResult>? responseResults,
    TechnicalOrderEvent? providerActiveSignal,
    bool clearProviderActiveSignal = false,
    TechnicalOrderEvent? customerActionSignal,
    bool clearCustomerActionSignal = false,
  }) {
    return MessagingState(
      connection: connection ?? this.connection,
      messages: messages ?? this.messages,
      diagnosticMessages: diagnosticMessages ?? this.diagnosticMessages,
      historyStates: historyStates ?? this.historyStates,
      liveLocations: liveLocations ?? this.liveLocations,
      actionRequests: actionRequests ?? this.actionRequests,
      responseResults: responseResults ?? this.responseResults,
      providerActiveSignal:
          clearProviderActiveSignal
              ? null
              : providerActiveSignal ?? this.providerActiveSignal,
      customerActionSignal:
          clearCustomerActionSignal
              ? null
              : customerActionSignal ?? this.customerActionSignal,
    );
  }

  ConversationHistoryState historyFor(String conversationJid) =>
      historyStates[_bareJid(conversationJid)] ??
      const ConversationHistoryState();

  OrderActionRequest? requestForOrder(
    int orderId, {
    String? action,
    String? popupPolicy,
    bool includeDismissed = false,
  }) {
    final normalizedAction = action?.trim().toLowerCase().replaceAll('-', '_');
    final candidates =
        actionRequests.where((request) {
            if (request.orderId != orderId ||
                request.responseSent ||
                request.submitting ||
                (!includeDismissed && request.dismissed) ||
                request.isExpired) {
              return false;
            }
            if (popupPolicy != null && request.popupPolicy != popupPolicy) {
              return false;
            }
            if (normalizedAction != null &&
                normalizedAction.isNotEmpty &&
                !request.allows(normalizedAction)) {
              return false;
            }
            return true;
          }).toList()
          ..sort((left, right) => right.receivedAt.compareTo(left.receivedAt));
    return candidates.isEmpty ? null : candidates.first;
  }

  bool responsePendingForOrderAction(int orderId, String action) {
    final normalized = action.trim().toLowerCase().replaceAll('-', '_');
    return actionRequests.any(
      (request) =>
          request.orderId == orderId &&
          request.responseSent &&
          request.allows(normalized),
    );
  }
}

class MessagingController extends Notifier<MessagingState> {
  bool _connecting = false;
  bool _connected = false;
  final Set<String> _joinedRooms = {};
  final Map<String, Future<void>> _historyInFlight = {};
  final Map<String, DateTime> _historyActivity = {};
  StreamSubscription<ChatMessageModel>? _messageSubscription;
  StreamSubscription<String>? _stateSubscription;
  Timer? _expiryTimer;
  Timer? _locationExpiryTimer;
  final Map<String, Timer> _offerRetryTimers = {};
  final Map<String, Map<String, dynamic>> _offerResponsePayloads = {};
  final Map<String, String> _offerResponseTargets = {};

  @override
  MessagingState build() {
    ref.onDispose(() {
      _messageSubscription?.cancel();
      _stateSubscription?.cancel();
      _expiryTimer?.cancel();
      _locationExpiryTimer?.cancel();
      for (final timer in _offerRetryTimers.values) {
        timer.cancel();
      }
    });
    final gateway = ref.read(xmppGatewayProvider);
    _messageSubscription = gateway.messages.listen(_acceptMessage);
    _stateSubscription = gateway.connectionStates.listen((value) {
      final normalized = value.toLowerCase();
      // TCP `Connected` is not enough for XMPP operations. Native iOS emits
      // `Authenticated` only after SASL authentication has actually completed.
      if (normalized.contains('authenticated')) {
        _connected = true;
      }
      if (normalized.contains('disconnected') ||
          normalized.contains('logout') ||
          normalized.contains('failed') ||
          normalized.contains('error')) {
        _connected = false;
        _joinedRooms.clear();
        // Native MAM requests are completed/cancelled by the transport on
        // disconnect. Keep their Futures registered until whenComplete() runs
        // so a reconnect cannot start a duplicate request for the same JID.
        _historyActivity.clear();
      }
      state = state.copyWith(connection: value);
    });
    return const MessagingState();
  }

  void _acceptMessage(ChatMessageModel message) {
    _storeMessage(message);
    final messageJid = _bareJid(message.roomJid);
    if (state.historyFor(messageJid).isLoading) {
      _historyActivity[messageJid] = DateTime.now();
    }

    final envelope = _jsonEnvelope(message.body);
    if (_shouldRecordHandlerDiagnostic(message, envelope) ||
        _shouldRecordOrderLocationDiagnostic(message, envelope)) {
      _recordDiagnosticMessage(message);
    }
    final event = envelope['event']?.toString() ?? '';
    // MAM is historical data. It may populate chat/notification presentation,
    // but archived protocol events must never recreate live action prompts,
    // location state or handler-response banners.
    if (message.archived && event.isNotEmpty) return;
    if (event == 'order.location.update') {
      _acceptLiveLocation(envelope, message);
      return;
    }
    if (event == 'order.location.sharing') {
      _acceptLocationSharing(envelope, message);
      return;
    }
    if (!message.outgoing && event == 'order.action.required') {
      unawaited(_acceptActionRequest(envelope, message.sentAt));
      return;
    }
    if (!message.outgoing && event == 'order.action.response-result') {
      _acceptResponseResult(envelope);
      return;
    }
    if (event == 'order.action.response' || event == 'order.action.intent') {
      return;
    }

    final technicalEvent = TechnicalOrderEvent.tryParse(message.body);
    if (!technicalEvent.isValid) return;
    if (technicalEvent.event == 'order.provider.active' &&
        technicalEvent.payload['active_mode'] == true) {
      state = state.copyWith(providerActiveSignal: technicalEvent);
    }
    if (technicalEvent.event == 'order.customer.action.required' &&
        technicalEvent.payload['customer_action'] == 'bind_card' &&
        technicalEvent.payload['customer_action_target'] == 'client') {
      state = state.copyWith(customerActionSignal: technicalEvent);
    }
    clearOrderActionRequests(technicalEvent.orderId);
    _refreshOrder(technicalEvent.orderId);
  }

  void _storeMessage(ChatMessageModel message) {
    final messages = state.messages.toList(growable: true);
    final index = messages.indexWhere(
      (item) => chatMessagesAreSame(item, message),
    );
    if (index >= 0) {
      messages[index] = mergeChatMessage(messages[index], message);
    } else {
      messages.add(message);
    }
    messages.sort((left, right) => left.sentAt.compareTo(right.sentAt));
    state = state.copyWith(messages: messages);
  }

  void _updateMessageDelivery(
    String roomJid,
    String id,
    ChatMessageDeliveryState deliveryState,
  ) {
    final jid = _bareJid(roomJid);

    List<ChatMessageModel> update(List<ChatMessageModel> source) => source
        .map((message) {
          if (_bareJid(message.roomJid) != jid || message.id != id) {
            return message;
          }
          return mergeChatMessage(
            message,
            message.copyWith(deliveryState: deliveryState),
          );
        })
        .toList(growable: false);

    final hasMessage = state.messages.any(
      (message) => _bareJid(message.roomJid) == jid && message.id == id,
    );
    final hasDiagnostic = state.diagnosticMessages.any(
      (message) => _bareJid(message.roomJid) == jid && message.id == id,
    );
    if (!hasMessage && !hasDiagnostic) return;
    state = state.copyWith(
      messages: hasMessage ? update(state.messages) : state.messages,
      diagnosticMessages:
          hasDiagnostic
              ? update(state.diagnosticMessages)
              : state.diagnosticMessages,
    );
  }

  void _acceptLiveLocation(
    Map<String, dynamic> envelope,
    ChatMessageModel message,
  ) {
    LiveOrderLocation location;
    try {
      location = LiveOrderLocation.fromJson(envelope);
    } catch (_) {
      return;
    }
    if (location.orderId <= 0 ||
        location.eventId.isEmpty ||
        location.senderUid.trim().isEmpty ||
        location.isExpired ||
        !_validLocationTransport(
          location.orderId,
          location.senderUid,
          message,
        )) {
      return;
    }
    final current = state.liveLocations[location.orderId]?[location.party];
    if (current != null &&
        !location.recordedAt.isAfter(current.recordedAt) &&
        location.eventId != current.eventId) {
      return;
    }
    final orderLocations = Map<OrderLocationParty, LiveOrderLocation>.from(
      state.liveLocations[location.orderId] ?? const {},
    )..[location.party] = location;
    state = state.copyWith(
      liveLocations: {
        ...state.liveLocations,
        location.orderId: Map.unmodifiable(orderLocations),
      },
    );
    _scheduleLocationExpiryPrune();
  }

  void _acceptLocationSharing(
    Map<String, dynamic> envelope,
    ChatMessageModel message,
  ) {
    if (envelope['enabled'] != false) return;
    final orderId = int.tryParse(envelope['order_id']?.toString() ?? '') ?? 0;
    final party = orderLocationPartyFromCode(envelope['sender_role']);
    final senderUid = envelope['sender_uid']?.toString() ?? '';
    if (orderId <= 0 ||
        party == null ||
        senderUid.trim().isEmpty ||
        !_validLocationTransport(orderId, senderUid, message)) {
      return;
    }
    final orderLocations = Map<OrderLocationParty, LiveOrderLocation>.from(
      state.liveLocations[orderId] ?? const {},
    )..remove(party);
    final values = Map<int, Map<OrderLocationParty, LiveOrderLocation>>.from(
      state.liveLocations,
    );
    if (orderLocations.isEmpty) {
      values.remove(orderId);
    } else {
      values[orderId] = Map.unmodifiable(orderLocations);
    }
    state = state.copyWith(liveLocations: values);
    _scheduleLocationExpiryPrune();
  }

  bool _validLocationTransport(
    int orderId,
    String declaredUid,
    ChatMessageModel message,
  ) {
    final session = ref.read(sessionControllerProvider).value;
    final manifest = session?.manifest;
    final config = ref.read(runtimeXmppConfigProvider);
    if (manifest?.features['order_location'] != true || !config.enabled) {
      return false;
    }
    final expectedRoom = _bareJid(
      OrderRoomConvention(
        config,
      ).roomJid(orderId, manifest!.orderLocation.roomType),
    );
    if (_bareJid(message.roomJid) != expectedRoom) return false;

    final actualSender = _bareJid(
      message.senderJid.trim().isNotEmpty ? message.senderJid : message.from,
    );
    if (actualSender.isEmpty || actualSender.endsWith('@${config.mucDomain}')) {
      return true;
    }
    final expectedSender =
        '${declaredUid.trim()}@${config.domain}'.toLowerCase();
    return actualSender == expectedSender;
  }

  void _scheduleLocationExpiryPrune() {
    _locationExpiryTimer?.cancel();
    final expirations =
        state.liveLocations.values
            .expand((values) => values.values)
            .map((location) => location.expiresAt)
            .toList()
          ..sort();
    if (expirations.isEmpty) return;
    final delay = expirations.first.difference(DateTime.now());
    _locationExpiryTimer = Timer(
      delay.isNegative
          ? Duration.zero
          : delay + const Duration(milliseconds: 50),
      _pruneExpiredLocations,
    );
  }

  void _pruneExpiredLocations() {
    final values = <int, Map<OrderLocationParty, LiveOrderLocation>>{};
    for (final entry in state.liveLocations.entries) {
      final active = <OrderLocationParty, LiveOrderLocation>{
        for (final location in entry.value.entries)
          if (!location.value.isExpired) location.key: location.value,
      };
      if (active.isNotEmpty) values[entry.key] = Map.unmodifiable(active);
    }
    state = state.copyWith(liveLocations: values);
    _scheduleLocationExpiryPrune();
  }

  bool _shouldRecordHandlerDiagnostic(
    ChatMessageModel message,
    Map<String, dynamic> envelope,
  ) {
    final session = ref.read(sessionControllerProvider).value;
    if (session?.manifest?.features['xmpp_diagnostics'] != true ||
        message.outgoing) {
      return false;
    }

    final config = ref.read(runtimeXmppConfigProvider);
    final conversation = _bareJid(message.roomJid);
    if (conversation.isEmpty ||
        conversation.endsWith('@${config.mucDomain.toLowerCase()}')) {
      return false;
    }

    final source = _bareJid(
      message.from.trim().isNotEmpty ? message.from : message.roomJid,
    );
    if (source.isEmpty || !source.endsWith('@${config.domain.toLowerCase()}')) {
      return false;
    }

    final localpart = source.split('@').first;
    if (localpart.startsWith('open_') || localpart.endsWith('_handler')) {
      return true;
    }

    final declaredHandler = _bareJid(
      (envelope['reply_to'] ?? envelope['handler_jid'] ?? '').toString(),
    );
    return declaredHandler.isNotEmpty && declaredHandler == source;
  }

  bool _shouldRecordOrderLocationDiagnostic(
    ChatMessageModel message,
    Map<String, dynamic> envelope,
  ) {
    final session = ref.read(sessionControllerProvider).value;
    if (session?.manifest?.features['xmpp_diagnostics'] != true) return false;

    final event = (envelope['event'] ?? '').toString();
    if (event == 'order.location.update' ||
        event == 'order.location.sharing' ||
        event == 'diagnostics.order_location.transport') {
      return true;
    }

    final manifest = session?.manifest;
    final config = ref.read(runtimeXmppConfigProvider);
    final conversation = _bareJid(message.roomJid);
    if (manifest == null || conversation.isEmpty || config.mucDomain.isEmpty) {
      return false;
    }
    final roomType = manifest.orderLocation.roomType.trim();
    if (roomType.isEmpty) return false;
    final localpart = conversation.split('@').first;
    return conversation.endsWith('@${config.mucDomain.toLowerCase()}') &&
        localpart.endsWith('_$roomType');
  }

  void _recordDiagnosticMessage(ChatMessageModel message) {
    final key = '${_bareJid(message.roomJid)}|${message.id}';
    final values = state.diagnosticMessages.toList(growable: true);
    final index = values.indexWhere(
      (item) => '${_bareJid(item.roomJid)}|${item.id}' == key,
    );
    if (index >= 0) {
      values[index] = mergeChatMessage(values[index], message);
    } else {
      values.add(message);
    }
    values.sort((left, right) => left.sentAt.compareTo(right.sentAt));
    final trimmed =
        values.length <= 300 ? values : values.sublist(values.length - 300);
    state = state.copyWith(diagnosticMessages: trimmed);
  }

  void recordOrderLocationTransportDiagnostic({
    required int orderId,
    required String roomJid,
    required String operation,
    required String result,
    String error = '',
    Map<String, dynamic> details = const {},
  }) {
    final session = ref.read(sessionControllerProvider).value;
    if (session?.manifest?.features['xmpp_diagnostics'] != true) return;

    final config = ref.read(runtimeXmppConfigProvider);
    final uid = session?.bootstrap?.user.username.trim() ?? '';
    final ownJid =
        uid.isEmpty || config.domain.isEmpty ? '' : '$uid@${config.domain}';
    final now = DateTime.now().toUtc();
    final body = jsonEncode({
      'schema': 1,
      'event': 'diagnostics.order_location.transport',
      'event_id': const Uuid().v4(),
      'order_id': orderId,
      'operation': operation,
      'result': result,
      if (error.trim().isNotEmpty) 'error': error.trim(),
      ...details,
      'recorded_at': now.toIso8601String(),
    });
    _recordDiagnosticMessage(
      ChatMessageModel(
        id: const Uuid().v4(),
        roomJid: _bareJid(roomJid),
        from: ownJid,
        senderJid: ownJid,
        body: body,
        sentAt: now.toLocal(),
        outgoing: true,
        deliveryState: ChatMessageDeliveryState.received,
      ),
    );
  }

  Future<void> _acceptActionRequest(
    Map<String, dynamic> envelope,
    DateTime receivedAt,
  ) async {
    final request = OrderActionRequest.fromJson(
      envelope,
      receivedAt: receivedAt,
    );
    if (!request.isValid || request.isExpired) return;
    final dismissed =
        await ref
            .read(secureStorageProvider)
            .readLocalValue(request.storageKey) ==
        '1';
    final existing =
        state.actionRequests
            .where((item) => item.identityKey == request.identityKey)
            .firstOrNull;
    final prepared = request.copyWith(
      responseSent:
          existing?.eventId == request.eventId
              ? existing?.responseSent ?? false
              : false,
      submitting: existing?.submitting ?? false,
      dismissed: existing?.dismissed == true || dismissed,
    );
    final requests = state.actionRequests
      .where((item) => item.identityKey != request.identityKey)
      .toList(growable: true)..add(prepared);
    requests.sort((left, right) => left.receivedAt.compareTo(right.receivedAt));
    state = state.copyWith(actionRequests: requests);
    _scheduleExpiryPrune();
    _refreshOrder(request.orderId);
  }

  void _acceptResponseResult(Map<String, dynamic> envelope) {
    final result = OrderActionResponseResult.fromJson(envelope);
    if (result.orderId <= 0) return;
    final results = state.responseResults
      .where(
        (item) =>
            item.eventId != result.eventId ||
            item.roundId != result.roundId ||
            item.code != result.code,
      )
      .toList(growable: true)..add(result);

    bool matches(OrderActionRequest request) =>
        result.offerId.isNotEmpty
            ? request.offerId == result.offerId
            : request.roundId == result.roundId;
    const terminalCodes = {
      'winner_selected',
      'round_completed',
      'round_closed',
      'round_expired',
      'unknown_round',
      'unknown_offer',
      'round_context_mismatch',
      'lost',
    };
    final terminal = result.accepted || terminalCodes.contains(result.code);
    final requests = state.actionRequests
        .where((request) => !(terminal && matches(request)))
        .map(
          (request) =>
              matches(request) ? request.copyWith(submitting: false) : request,
        )
        .toList(growable: false);
    if (result.offerId.isNotEmpty) {
      _cancelOfferRetry(result.offerId);
    }
    state = state.copyWith(
      actionRequests: requests,
      responseResults:
          results.length <= 30 ? results : results.sublist(results.length - 30),
    );
    _scheduleExpiryPrune();
    _refreshOrder(result.orderId);
    if (result.accepted) {
      Future<void>.delayed(
        const Duration(seconds: 2),
        () => _refreshOrder(result.orderId),
      );
      Future<void>.delayed(
        const Duration(seconds: 6),
        () => _refreshOrder(result.orderId),
      );
    }
  }

  Future<OrderActionRequest?> waitForOrderActionRequest(
    int orderId,
    String action, {
    bool includeDismissed = true,
  }) async {
    final normalized = action.trim().toLowerCase().replaceAll('-', '_');
    OrderActionRequest? current() => state.requestForOrder(
      orderId,
      action: normalized,
      includeDismissed: includeDismissed,
    );

    var request = current();
    if (request != null) return request;
    await connect();
    final timeout = ref.read(xmppOrderActionWaitTimeoutProvider);
    final deadline = DateTime.now().add(timeout);
    while (DateTime.now().isBefore(deadline)) {
      await Future<void>.delayed(const Duration(milliseconds: 100));
      request = current();
      if (request != null) return request;
    }
    return null;
  }

  Future<void> sendOrderActionResponse(
    OrderActionRequest request,
    String action, {
    GeoPoint? location,
  }) async {
    final normalized = action.trim().toLowerCase().replaceAll('-', '_');
    if (!request.allows(normalized)) {
      throw StateError('Обработчик не ожидает действие «$normalized».');
    }
    if (request.isExpired) {
      removeActionRequest(request.identityKey);
      throw StateError('Срок действия предложения истёк.');
    }
    _updateRequest(
      request.identityKey,
      (item) => item.copyWith(submitting: true),
    );
    final eventId = const Uuid().v4();
    final response =
        const {
              'decline',
              'refuse',
              'cancel',
              'force_majeure',
            }.contains(normalized)
            ? 'decline'
            : 'accept';
    final payload = <String, dynamic>{
      'schema': 1,
      'event': 'order.action.response',
      'event_id': eventId,
      'round_id': request.roundId,
      if (request.offerId.isNotEmpty) 'offer_id': request.offerId,
      'ticket_id': request.ticketId,
      'order_id': request.orderId,
      'status': request.status,
      'action': normalized,
      'response': response,
      if (location != null) 'action_payload': {'location': location.toJson()},
    };
    try {
      await connect();
      await sendDirect(request.handlerJid, jsonEncode(payload));
      if (request.isFullscreenOffer) {
        _offerResponsePayloads[request.identityKey] = payload;
        _offerResponseTargets[request.identityKey] = request.handlerJid;
        _scheduleOfferRetry(request.identityKey);
      } else {
        _updateRequest(
          request.identityKey,
          (item) => item.copyWith(submitting: false, responseSent: true),
        );
      }
    } catch (_) {
      _updateRequest(
        request.identityKey,
        (item) => item.copyWith(submitting: false),
      );
      rethrow;
    }
  }

  Future<void> dismissActionRequest(OrderActionRequest request) async {
    await ref
        .read(secureStorageProvider)
        .writeLocalValue(request.storageKey, '1');
    _updateRequest(request.roundId, (item) => item.copyWith(dismissed: true));
  }

  void removeActionRequest(String identityKey) {
    _cancelOfferRetry(identityKey);
    state = state.copyWith(
      actionRequests: state.actionRequests
          .where((item) => item.identityKey != identityKey)
          .toList(growable: false),
    );
    _scheduleExpiryPrune();
  }

  void clearOrderActionRequests(int orderId) {
    final filtered = state.actionRequests
        .where((item) => item.orderId != orderId)
        .toList(growable: false);
    if (filtered.length != state.actionRequests.length) {
      state = state.copyWith(actionRequests: filtered);
    }
  }

  void _updateRequest(
    String identityKey,
    OrderActionRequest Function(OrderActionRequest request) update,
  ) {
    state = state.copyWith(
      actionRequests: state.actionRequests
          .map((item) => item.identityKey == identityKey ? update(item) : item)
          .toList(growable: false),
    );
  }

  void _scheduleExpiryPrune() {
    _expiryTimer?.cancel();
    final expirations =
        state.actionRequests
            .map((item) => item.expiresAt)
            .whereType<DateTime>()
            .toList()
          ..sort();
    if (expirations.isEmpty) return;
    final delay = expirations.first.difference(DateTime.now());
    _expiryTimer = Timer(
      delay.isNegative
          ? Duration.zero
          : delay + const Duration(milliseconds: 50),
      _pruneExpiredActionRequests,
    );
  }

  void _pruneExpiredActionRequests() {
    final expiredKeys =
        state.actionRequests
            .where((item) => item.isExpired)
            .map((item) => item.identityKey)
            .toSet();
    for (final key in expiredKeys) {
      _cancelOfferRetry(key);
    }
    if (expiredKeys.isNotEmpty) {
      state = state.copyWith(
        actionRequests: state.actionRequests
            .where((item) => !expiredKeys.contains(item.identityKey))
            .toList(growable: false),
      );
    }
    _scheduleExpiryPrune();
  }

  void _scheduleOfferRetry(String identityKey) {
    _offerRetryTimers.remove(identityKey)?.cancel();
    _offerRetryTimers[identityKey] = Timer(
      const Duration(seconds: 5),
      () => unawaited(_retryOfferResponse(identityKey)),
    );
  }

  Future<void> _retryOfferResponse(String identityKey) async {
    final request =
        state.actionRequests
            .where((item) => item.identityKey == identityKey)
            .firstOrNull;
    final payload = _offerResponsePayloads[identityKey];
    final target = _offerResponseTargets[identityKey];
    if (request == null ||
        payload == null ||
        target == null ||
        request.isExpired) {
      if (request?.isExpired == true) removeActionRequest(identityKey);
      _cancelOfferRetry(identityKey);
      return;
    }
    final retryPayload = <String, dynamic>{
      ...payload,
      'event_id': const Uuid().v4(),
    };
    try {
      await connect();
      await sendDirect(target, jsonEncode(retryPayload));
    } catch (_) {
      // Keep the full-screen offer active and retry until acknowledgement or TTL.
    }
    if (state.actionRequests.any((item) => item.identityKey == identityKey)) {
      _scheduleOfferRetry(identityKey);
    }
  }

  void _cancelOfferRetry(String identityKey) {
    _offerRetryTimers.remove(identityKey)?.cancel();
    _offerResponsePayloads.remove(identityKey);
    _offerResponseTargets.remove(identityKey);
  }

  void _refreshOrder(int orderId) {
    ref.invalidate(orderDetailProvider(orderId));
    ref.invalidate(additionalSpendingProvider(orderId));
    ref.invalidate(ordersPageProvider);
    ref.invalidate(activeProviderOrderProvider);
  }

  Future<void> connect() async {
    final config = ref.read(runtimeXmppConfigProvider);
    if (!config.enabled || _connected || _connecting) return;
    final session = ref.read(sessionControllerProvider).value;
    final password = await ref.read(secureStorageProvider).readXmppPassword();
    final uid = session?.bootstrap?.user.username;
    if (uid == null || password == null) return;
    _connecting = true;
    try {
      await ref
          .read(xmppGatewayProvider)
          .connect(uid: uid, password: password, config: config);
      // NativeXmppGateway.connect() now returns only after authentication is
      // confirmed by an event or by the native connection status.
      _connected = true;
    } finally {
      _connecting = false;
    }
  }

  Future<void> disconnect() async {
    _connected = false;
    _joinedRooms.clear();
    _historyInFlight.clear();
    _historyActivity.clear();
    _locationExpiryTimer?.cancel();
    state = state.copyWith(
      historyStates: const {},
      liveLocations: const {},
      clearProviderActiveSignal: true,
      clearCustomerActionSignal: true,
    );
    await ref.read(xmppGatewayProvider).disconnect();
  }

  Future<void> join(String roomJid) async {
    final jid = _bareJid(roomJid);
    if (jid.isEmpty || !_joinedRooms.add(jid)) return;
    try {
      await ref
          .read(xmppGatewayProvider)
          .join(jid)
          .timeout(ref.read(xmppJoinTimeoutProvider));
    } catch (_) {
      _joinedRooms.remove(jid);
      rethrow;
    }
  }

  Future<void> requestPersonalHistory() async {
    await connect();
    if (!_connected) {
      throw StateError('XMPP is not authenticated');
    }
    await ref
        .read(xmppGatewayProvider)
        .requestPersonalHistory()
        .timeout(ref.read(xmppHistoryRequestTimeoutProvider));
  }

  Future<void> requestNotificationHistory(
    Iterable<SupportConversation> conversations, {
    int maxRooms = 20,
  }) async {
    await requestPersonalHistory();
    final seen = <String>{};
    var roomCount = 0;
    for (final conversation in conversations) {
      if (!conversation.isRoom || roomCount >= maxRooms) continue;
      final jid = _bareJid(conversation.jid);
      if (jid.isEmpty || !seen.add(jid)) continue;
      roomCount += 1;
      try {
        await join(jid);
      } catch (_) {
        // MAM may still be available for an affiliated room even when the
        // current live join cannot be established.
      }
      try {
        await requestHistory(jid, force: true);
      } catch (_) {
        // One unavailable room must not prevent the rest of Notification
        // Center history from loading.
      }
    }
  }

  Future<void> requestHistory(String conversationJid, {bool force = false}) {
    final jid = _bareJid(conversationJid);
    if (jid.isEmpty) return Future<void>.value();
    final active = _historyInFlight[jid];
    if (active != null) return active;
    if (!force &&
        state.historyFor(jid).phase == ConversationHistoryPhase.loaded) {
      return Future<void>.value();
    }

    late final Future<void> request;
    request = _requestHistory(jid).whenComplete(() {
      if (identical(_historyInFlight[jid], request)) {
        _historyInFlight.remove(jid);
      }
    });
    _historyInFlight[jid] = request;
    return request;
  }

  Future<void> _requestHistory(String jid) async {
    final attemptAt = DateTime.now();
    _setHistoryState(
      jid,
      ConversationHistoryState(
        phase: ConversationHistoryPhase.loading,
        lastAttemptAt: attemptAt,
      ),
    );
    _historyActivity[jid] = attemptAt;
    try {
      await ref
          .read(xmppGatewayProvider)
          .requestHistory(jid)
          .timeout(ref.read(xmppHistoryRequestTimeoutProvider));
      await _waitForHistorySettle(jid);
      _setHistoryState(
        jid,
        ConversationHistoryState(
          phase: ConversationHistoryPhase.loaded,
          lastAttemptAt: attemptAt,
          lastSuccessAt: DateTime.now(),
        ),
      );
    } on TimeoutException {
      _setHistoryState(
        jid,
        ConversationHistoryState(
          phase: ConversationHistoryPhase.timeout,
          lastAttemptAt: attemptAt,
          errorMessage:
              'Не удалось загрузить историю: превышено время ожидания.',
        ),
      );
      rethrow;
    } catch (_) {
      _setHistoryState(
        jid,
        ConversationHistoryState(
          phase: ConversationHistoryPhase.error,
          lastAttemptAt: attemptAt,
          errorMessage: 'Не удалось загрузить историю сообщений.',
        ),
      );
      rethrow;
    }
  }

  Future<void> _waitForHistorySettle(String jid) async {
    final quiet = ref.read(xmppHistorySettleDelayProvider);
    final maximum = ref.read(xmppHistoryMaxSettleProvider);
    if (quiet == Duration.zero || maximum == Duration.zero) return;
    final started = DateTime.now();
    while (DateTime.now().difference(started) < maximum) {
      final activity = _historyActivity[jid] ?? started;
      final elapsed = DateTime.now().difference(activity);
      if (elapsed >= quiet) return;
      await Future<void>.delayed(quiet - elapsed);
    }
  }

  void _setHistoryState(String jid, ConversationHistoryState history) {
    state = state.copyWith(
      historyStates: {...state.historyStates, _bareJid(jid): history},
    );
  }

  Future<void> prepareConversations(
    Iterable<SupportConversation> conversations, {
    bool forceHistory = false,
  }) async {
    // The support list must not create a join/MAM storm. MUC join and archive
    // loading are conversation-scoped operations and happen only when the
    // user opens a chat. Keep the parameters for call-site compatibility.
    await connect();
  }

  Future<void> sendGroup(String roomJid, String body) =>
      _sendMessage(roomJid, body, group: true);

  Future<void> sendDirect(String userJid, String body) =>
      _sendMessage(userJid, body, group: false);

  Future<void> _sendMessage(
    String conversationJid,
    String body, {
    required bool group,
  }) async {
    final jid = _bareJid(conversationJid);
    final id = const Uuid().v4();
    final sentAt = DateTime.now();
    final session = ref.read(sessionControllerProvider).value;
    final uid = session?.bootstrap?.user.username.trim() ?? '';
    final config = ref.read(runtimeXmppConfigProvider);
    final ownJid =
        uid.isEmpty || config.domain.isEmpty ? '' : '$uid@${config.domain}';
    final localMessage = ChatMessageModel(
      id: id,
      roomJid: jid,
      from: ownJid,
      senderJid: ownJid,
      body: body,
      sentAt: sentAt,
      outgoing: true,
      deliveryState: ChatMessageDeliveryState.sending,
    );
    _storeMessage(localMessage);
    final envelope = _jsonEnvelope(body);
    if (_shouldRecordOrderLocationDiagnostic(localMessage, envelope)) {
      _recordDiagnosticMessage(localMessage);
    }
    try {
      final gateway = ref.read(xmppGatewayProvider);
      if (group) {
        await gateway.sendGroupMessage(jid, body, id: id, sentAt: sentAt);
      } else {
        await gateway.sendDirectMessage(jid, body, id: id, sentAt: sentAt);
      }
      _updateMessageDelivery(jid, id, ChatMessageDeliveryState.sent);
    } catch (_) {
      _updateMessageDelivery(jid, id, ChatMessageDeliveryState.failed);
      rethrow;
    }
  }

  Future<void> send(String roomJid, String body) => sendGroup(roomJid, body);
}

final messagingControllerProvider =
    NotifierProvider<MessagingController, MessagingState>(
      MessagingController.new,
    );

Map<String, dynamic> _jsonEnvelope(String source) {
  try {
    final value = jsonDecode(source);
    return value is Map<String, dynamic> ? value : const {};
  } catch (_) {
    return const {};
  }
}

String _bareJid(String value) => value.trim().split('/').first.toLowerCase();

extension _FirstOrNull<T> on Iterable<T> {
  T? get firstOrNull => isEmpty ? null : first;
}
