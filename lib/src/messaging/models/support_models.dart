import 'package:sharix_mobile/src/core/utils/json.dart';

enum SupportConversationKind { room, direct, auxiliary }

class SupportConversation {
  const SupportConversation({
    required this.id,
    required this.kind,
    required this.jid,
    required this.name,
    required this.title,
    required this.source,
    required this.conversationType,
    required this.canSend,
    this.businessId,
    this.diagnosticKind = '',
  });

  factory SupportConversation.fromJson(Object? source) {
    final json = jsonMap(source);
    return SupportConversation(
      id: jsonString(json['id']),
      kind: switch (jsonString(json['kind'])) {
        'direct' => SupportConversationKind.direct,
        'auxiliary' => SupportConversationKind.auxiliary,
        _ => SupportConversationKind.room,
      },
      jid: jsonString(json['jid']).toLowerCase(),
      name: jsonString(json['name']),
      title: jsonString(json['title'], jsonString(json['jid'])),
      source: jsonString(json['source']),
      conversationType: jsonString(json['conversation_type']),
      businessId:
          json['business_id'] == null ? null : jsonInt(json['business_id']),
      canSend: jsonBool(json['can_send'], true),
      diagnosticKind: jsonString(json['diagnostic_kind']),
    );
  }

  final String id;
  final SupportConversationKind kind;
  final String jid;
  final String name;
  final String title;
  final String source;
  final String conversationType;
  final int? businessId;
  final bool canSend;
  final String diagnosticKind;

  bool get isRoom => kind == SupportConversationKind.room;
  bool get isDirect => kind == SupportConversationKind.direct;
  bool get isAuxiliary => kind == SupportConversationKind.auxiliary;
  bool get isEventsRoom => conversationType == 'events';
  bool get isOrderLocation => conversationType == 'order_location';
  bool get isOrderLocationDiagnostic =>
      source == 'diagnostics' && diagnosticKind == 'order_location';
  bool get isTechnicalOrderRoom =>
      conversationType == 'events' || conversationType == 'order_location';
}

class SupportConversationsPayload {
  const SupportConversationsPayload({
    required this.available,
    required this.reason,
    required this.rooms,
    required this.conversations,
    required this.diagnostics,
    required this.orderChannels,
    required this.warnings,
  });

  factory SupportConversationsPayload.fromJson(Object? source) {
    final json = jsonMap(source);
    return SupportConversationsPayload(
      available: jsonBool(json['available']),
      reason: jsonString(json['reason']),
      rooms: jsonList(json['rooms'])
          .map(SupportConversation.fromJson)
          .where((item) => item.jid.isNotEmpty)
          .toList(growable: false),
      conversations: jsonList(json['conversations'])
          .map(SupportConversation.fromJson)
          .where((item) => item.jid.isNotEmpty)
          .toList(growable: false),
      diagnostics: jsonList(json['diagnostics'])
          .map(SupportConversation.fromJson)
          .where((item) => item.jid.isNotEmpty)
          .toList(growable: false),
      orderChannels: jsonList(json['order_channels'])
          .map(SupportConversation.fromJson)
          .where((item) => item.jid.isNotEmpty)
          .toList(growable: false),
      warnings: jsonList(json['warnings'])
          .map((item) => item.toString())
          .where((item) => item.trim().isNotEmpty)
          .toList(growable: false),
    );
  }

  final bool available;
  final String reason;
  final List<SupportConversation> rooms;
  final List<SupportConversation> conversations;
  final List<SupportConversation> diagnostics;
  final List<SupportConversation> orderChannels;
  final List<String> warnings;

  List<SupportConversation> get all => [
    ...rooms,
    ...conversations,
    ...diagnostics,
  ];

  List<SupportConversation> orderChannelsForOrder(int orderId) {
    final result = orderChannels
        .where((conversation) => conversation.businessId == orderId)
        .toList(growable: false);
    return result;
  }

  List<SupportConversation> roomsForOrder(int orderId) => orderChannelsForOrder(
    orderId,
  ).where((conversation) => conversation.isRoom).toList(growable: false);
}
