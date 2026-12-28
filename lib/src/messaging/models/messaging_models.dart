import 'dart:convert';

import 'package:sharix_mobile/src/config/build_profile.dart';
import 'package:sharix_mobile/src/core/models/mobile_models.dart';
import 'package:sharix_mobile/src/core/utils/json.dart';

enum ChatMessageDeliveryState { received, sending, sent, failed, confirmed }

class ChatMessageModel {
  const ChatMessageModel({
    required this.id,
    required this.roomJid,
    required this.from,
    this.senderJid = '',
    required this.body,
    required this.sentAt,
    required this.outgoing,
    this.archived = false,
    this.deliveryState = ChatMessageDeliveryState.received,
  });

  final String id;
  final String roomJid;
  final String from;
  final String senderJid;
  final String body;
  final DateTime sentAt;
  final bool outgoing;
  final bool archived;
  final ChatMessageDeliveryState deliveryState;

  ChatMessageModel copyWith({
    String? id,
    String? roomJid,
    String? from,
    String? senderJid,
    String? body,
    DateTime? sentAt,
    bool? outgoing,
    bool? archived,
    ChatMessageDeliveryState? deliveryState,
  }) {
    return ChatMessageModel(
      id: id ?? this.id,
      roomJid: roomJid ?? this.roomJid,
      from: from ?? this.from,
      senderJid: senderJid ?? this.senderJid,
      body: body ?? this.body,
      sentAt: sentAt ?? this.sentAt,
      outgoing: outgoing ?? this.outgoing,
      archived: archived ?? this.archived,
      deliveryState: deliveryState ?? this.deliveryState,
    );
  }
}

enum ConversationHistoryPhase { idle, loading, loaded, timeout, error }

class ConversationHistoryState {
  const ConversationHistoryState({
    this.phase = ConversationHistoryPhase.idle,
    this.lastAttemptAt,
    this.lastSuccessAt,
    this.errorMessage = '',
  });

  final ConversationHistoryPhase phase;
  final DateTime? lastAttemptAt;
  final DateTime? lastSuccessAt;
  final String errorMessage;

  bool get isLoading => phase == ConversationHistoryPhase.loading;
  bool get hasError =>
      phase == ConversationHistoryPhase.timeout ||
      phase == ConversationHistoryPhase.error;

  ConversationHistoryState copyWith({
    ConversationHistoryPhase? phase,
    DateTime? lastAttemptAt,
    DateTime? lastSuccessAt,
    String? errorMessage,
  }) {
    return ConversationHistoryState(
      phase: phase ?? this.phase,
      lastAttemptAt: lastAttemptAt ?? this.lastAttemptAt,
      lastSuccessAt: lastSuccessAt ?? this.lastSuccessAt,
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }
}

ChatMessageModel mergeChatMessage(
  ChatMessageModel current,
  ChatMessageModel incoming,
) {
  final outgoing = current.outgoing || incoming.outgoing;
  final deliveryState =
      outgoing
          ? _strongerDeliveryState(
            current.deliveryState,
            incoming.deliveryState,
          )
          : ChatMessageDeliveryState.received;
  return ChatMessageModel(
    id: current.id.isNotEmpty ? current.id : incoming.id,
    roomJid: incoming.roomJid.isNotEmpty ? incoming.roomJid : current.roomJid,
    from: incoming.from.isNotEmpty ? incoming.from : current.from,
    senderJid:
        incoming.senderJid.isNotEmpty ? incoming.senderJid : current.senderJid,
    body: incoming.body.isNotEmpty ? incoming.body : current.body,
    sentAt:
        incoming.archived && current.outgoing
            ? current.sentAt
            : incoming.sentAt,
    outgoing: outgoing,
    archived: current.archived || incoming.archived,
    deliveryState: deliveryState,
  );
}

bool chatMessagesAreSame(ChatMessageModel left, ChatMessageModel right) {
  if (_bareMessageJid(left.roomJid) != _bareMessageJid(right.roomJid)) {
    return false;
  }
  if (left.id.isNotEmpty && right.id.isNotEmpty && left.id == right.id) {
    return true;
  }
  if (!left.outgoing ||
      !right.outgoing ||
      left.body != right.body ||
      left.archived == right.archived) {
    return false;
  }
  return left.sentAt.difference(right.sentAt).abs() <=
      const Duration(seconds: 20);
}

ChatMessageDeliveryState _strongerDeliveryState(
  ChatMessageDeliveryState left,
  ChatMessageDeliveryState right,
) {
  int rank(ChatMessageDeliveryState state) => switch (state) {
    ChatMessageDeliveryState.received => 0,
    ChatMessageDeliveryState.sending => 1,
    ChatMessageDeliveryState.sent => 2,
    ChatMessageDeliveryState.failed => 3,
    ChatMessageDeliveryState.confirmed => 4,
  };
  return rank(right) > rank(left) ? right : left;
}

String _bareMessageJid(String value) =>
    value.trim().split('/').first.toLowerCase();

class RuntimeXmppConfig {
  const RuntimeXmppConfig({
    required this.enabled,
    required this.host,
    required this.port,
    required this.domain,
    required this.mucDomain,
    required this.requireSsl,
    required this.connectionTlsMode,
    required this.useStreamManagement,
    required this.automaticReconnection,
    required this.resourcePrefix,
    required this.roomBasePattern,
  });

  factory RuntimeXmppConfig.fromSession({
    required BuildProfile profile,
    MobileManifest? manifest,
    MobileBootstrap? bootstrap,
  }) {
    final api = bootstrap?.xmpp ?? const <String, dynamic>{};
    final apiEnabled =
        api.containsKey('enabled') ? jsonBool(api['enabled']) : api.isNotEmpty;
    final serviceCode =
        manifest?.serviceCode.trim().isNotEmpty == true
            ? manifest!.serviceCode.trim()
            : profile.service.code.trim();

    // Mobile transport overrides are intentionally separate from generic/server
    // ejabberd host/port values.  A complete explicit endpoint must use the
    // connection_* contract; otherwise the native XMPP client performs SRV
    // discovery from the XMPP domain.
    final apiConnectionHost = firstNonEmpty([api['connection_host']]) ?? '';
    final apiConnectionPort = jsonInt(api['connection_port'], 0);
    final apiTlsMode =
        (firstNonEmpty([api['connection_tls_mode']]) ?? 'auto').toLowerCase();
    final profileTlsMode = profile.xmpp.connectionTlsMode.trim().toLowerCase();
    final profileHasExplicitEndpoint =
        profile.xmpp.host.trim().isNotEmpty &&
        profile.xmpp.port > 0 &&
        _isExplicitXmppTlsMode(profileTlsMode);
    final apiHasExplicitEndpoint =
        apiConnectionHost.isNotEmpty &&
        apiConnectionPort > 0 &&
        _isExplicitXmppTlsMode(apiTlsMode);
    final host =
        apiHasExplicitEndpoint
            ? apiConnectionHost
            : profileHasExplicitEndpoint
            ? profile.xmpp.host.trim()
            : '';
    final port =
        apiHasExplicitEndpoint
            ? apiConnectionPort
            : profileHasExplicitEndpoint
            ? profile.xmpp.port
            : 0;
    final connectionTlsMode =
        apiHasExplicitEndpoint
            ? apiTlsMode
            : profileHasExplicitEndpoint
            ? profileTlsMode
            : 'auto';
    final domain = firstNonEmpty([api['domain'], profile.xmpp.domain]) ?? '';
    final mucDomain =
        firstNonEmpty([
          api['muc_service'],
          api['muc_domain'],
          profile.xmpp.mucDomain,
        ]) ??
        '';
    final defaultPattern = 'order_${_safeRoomFragment(serviceCode)}_{order_id}';
    final pattern = firstNonEmpty([api['room_base_pattern']]) ?? defaultPattern;
    final enabled =
        profile.xmpp.enabled &&
        bootstrap != null &&
        apiEnabled &&
        domain.isNotEmpty &&
        mucDomain.isNotEmpty;
    return RuntimeXmppConfig(
      enabled: enabled,
      host: host,
      port: port,
      domain: domain,
      mucDomain: mucDomain,
      requireSsl:
          api.containsKey('require_ssl')
              ? jsonBool(api['require_ssl'])
              : profile.xmpp.requireSsl,
      connectionTlsMode: connectionTlsMode,
      useStreamManagement: profile.xmpp.useStreamManagement,
      automaticReconnection: profile.xmpp.automaticReconnection,
      resourcePrefix: profile.xmpp.resourcePrefix,
      roomBasePattern:
          pattern.contains('{order_id}') ? pattern : defaultPattern,
    );
  }

  final bool enabled;
  final String host;
  final int port;
  final String domain;
  final String mucDomain;
  final bool requireSsl;
  final String connectionTlsMode;
  final bool useStreamManagement;
  final bool automaticReconnection;
  final String resourcePrefix;
  final String roomBasePattern;
}

bool _isExplicitXmppTlsMode(String value) =>
    value == 'starttls' || value == 'direct_tls';

class OrderRoomConvention {
  const OrderRoomConvention(this.config);
  final RuntimeXmppConfig config;

  String roomName(int orderId, String type) =>
      '${config.roomBasePattern.replaceAll('{order_id}', orderId.toString())}_${_safeRoomFragment(type)}';
  String roomJid(int orderId, String type) =>
      '${roomName(orderId, type)}@${config.mucDomain}';
}

String _safeRoomFragment(String value) =>
    value.toLowerCase().replaceAll(RegExp(r'[^a-z0-9_]+'), '_');

class TechnicalOrderEvent {
  const TechnicalOrderEvent({
    required this.event,
    required this.orderId,
    required this.payload,
  });
  factory TechnicalOrderEvent.tryParse(String source) {
    try {
      final json = jsonDecode(source) as Map<String, dynamic>;
      return TechnicalOrderEvent(
        event: json['event']?.toString() ?? '',
        orderId: int.tryParse(json['order_id']?.toString() ?? '') ?? 0,
        payload: json,
      );
    } catch (_) {
      return const TechnicalOrderEvent(event: '', orderId: 0, payload: {});
    }
  }
  final String event;
  final int orderId;
  final Map<String, dynamic> payload;
  bool get isValid => event.startsWith('order.') && orderId > 0;
}
