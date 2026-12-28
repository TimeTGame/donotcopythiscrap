import 'dart:convert';

import 'package:sharix_mobile/src/core/utils/json.dart';
import 'package:sharix_mobile/src/orders/models/order_models.dart';

class OrderActionRequest {
  const OrderActionRequest({
    required this.eventId,
    required this.roundId,
    required this.offerId,
    required this.ticketId,
    required this.orderId,
    required this.status,
    required this.handlerJid,
    required this.requiredAction,
    required this.alternativeAction,
    required this.allowedActions,
    required this.attempt,
    required this.attemptsTotal,
    required this.availableFrom,
    required this.dueAt,
    required this.popupPolicy,
    required this.title,
    required this.message,
    required this.context,
    required this.receivedAt,
    required this.createdAt,
    required this.expiresAt,
    this.responseSent = false,
    this.submitting = false,
    this.dismissed = false,
  });

  factory OrderActionRequest.fromJson(
    Map<String, dynamic> json, {
    DateTime? receivedAt,
  }) {
    return OrderActionRequest(
      eventId: jsonString(json['event_id']),
      roundId: jsonString(json['round_id']),
      offerId: jsonString(json['offer_id']),
      ticketId: jsonInt(json['ticket_id']),
      orderId: jsonInt(json['order_id']),
      status: jsonString(json['status']),
      handlerJid: firstNonEmpty([json['reply_to'], json['handler_jid']]) ?? '',
      requiredAction: _normalizeAction(jsonString(json['required_action'])),
      alternativeAction: _normalizeAction(
        jsonString(json['alternative_action']),
      ),
      allowedActions: jsonList(json['allowed_actions'])
          .map((item) => _normalizeAction(item.toString()))
          .where((item) => item.isNotEmpty)
          .toSet()
          .toList(growable: false),
      attempt: jsonInt(json['attempt']),
      attemptsTotal: jsonInt(json['attempts_total']),
      availableFrom: jsonDate(json['available_from']),
      dueAt: jsonDate(json['due_at']),
      popupPolicy: jsonString(json['popup_policy'], 'always'),
      title: jsonString(json['title']),
      message: jsonString(json['message']),
      context: jsonMap(json['context']),
      receivedAt: receivedAt ?? DateTime.now(),
      createdAt: jsonDate(json['created_at']) ?? receivedAt ?? DateTime.now(),
      expiresAt: jsonDate(json['expires_at']),
    );
  }

  final String eventId;
  final String roundId;
  final String offerId;
  final int ticketId;
  final int orderId;
  final String status;
  final String handlerJid;
  final String requiredAction;
  final String alternativeAction;
  final List<String> allowedActions;
  final int attempt;
  final int attemptsTotal;
  final DateTime? availableFrom;
  final DateTime? dueAt;
  final String popupPolicy;
  final String title;
  final String message;
  final Map<String, dynamic> context;
  final DateTime receivedAt;
  final DateTime createdAt;
  final DateTime? expiresAt;
  final bool responseSent;
  final bool submitting;
  final bool dismissed;

  bool get isValid =>
      roundId.isNotEmpty &&
      orderId > 0 &&
      ticketId > 0 &&
      handlerJid.isNotEmpty &&
      requiredAction.isNotEmpty;

  bool get isActiveOrderPolicy => popupPolicy == 'active_order';
  bool get isFullscreenOffer =>
      popupPolicy == 'fullscreen_offer' && offerId.isNotEmpty;
  bool get isExpired =>
      expiresAt != null && !DateTime.now().isBefore(expiresAt!);
  String get identityKey => offerId.isNotEmpty ? offerId : roundId;
  bool get isOnlineOnlyPolicy => popupPolicy == 'online_only';
  bool get canDismiss => requiredAction == 'finish';

  int? get serviceId {
    final order = jsonMap(context['order']);
    final value = jsonInt(order['service_id']);
    return value == 0 ? null : value;
  }

  String get controlPointFingerprint {
    final controlTime =
        (availableFrom ?? dueAt)?.toUtc().toIso8601String() ?? '';
    return '$handlerJid|$orderId|$status|$requiredAction|$controlTime';
  }

  String get storageKey =>
      'dismissed_order_action_${base64Url.encode(utf8.encode(controlPointFingerprint))}';

  bool allows(String action) {
    final normalized = _normalizeAction(action);
    if (normalized.isEmpty) return false;
    return allowedActions.contains(normalized) ||
        requiredAction == normalized ||
        alternativeAction == normalized;
  }

  bool matchesOrder(OrderModel order) {
    if (order.id != orderId) return false;
    final expectedNumeric = int.tryParse(status);
    final actualNumeric = jsonInt(order.raw['status']);
    if (expectedNumeric != null && actualNumeric != 0) {
      return expectedNumeric == actualNumeric;
    }
    return order.statusCode.toUpperCase() == status.toUpperCase();
  }

  OrderActionRequest copyWith({
    String? eventId,
    int? attempt,
    int? attemptsTotal,
    bool? responseSent,
    bool? submitting,
    bool? dismissed,
  }) {
    return OrderActionRequest(
      eventId: eventId ?? this.eventId,
      roundId: roundId,
      offerId: offerId,
      ticketId: ticketId,
      orderId: orderId,
      status: status,
      handlerJid: handlerJid,
      requiredAction: requiredAction,
      alternativeAction: alternativeAction,
      allowedActions: allowedActions,
      attempt: attempt ?? this.attempt,
      attemptsTotal: attemptsTotal ?? this.attemptsTotal,
      availableFrom: availableFrom,
      dueAt: dueAt,
      popupPolicy: popupPolicy,
      title: title,
      message: message,
      context: context,
      receivedAt: receivedAt,
      createdAt: createdAt,
      expiresAt: expiresAt,
      responseSent: responseSent ?? this.responseSent,
      submitting: submitting ?? this.submitting,
      dismissed: dismissed ?? this.dismissed,
    );
  }
}

class OrderActionResponseResult {
  const OrderActionResponseResult({
    required this.eventId,
    required this.roundId,
    required this.offerId,
    required this.ticketId,
    required this.orderId,
    required this.action,
    required this.accepted,
    required this.code,
    required this.outcome,
    required this.message,
  });

  factory OrderActionResponseResult.fromJson(Map<String, dynamic> json) {
    return OrderActionResponseResult(
      eventId: jsonString(json['event_id']),
      roundId: jsonString(json['round_id']),
      offerId: jsonString(json['offer_id']),
      ticketId: jsonInt(json['ticket_id']),
      orderId: jsonInt(json['order_id']),
      action: _normalizeAction(jsonString(json['action'])),
      accepted: jsonBool(json['accepted']),
      code: jsonString(json['code']),
      outcome: jsonString(json['outcome']),
      message: jsonString(json['message']),
    );
  }

  final String eventId;
  final String roundId;
  final String offerId;
  final int ticketId;
  final int orderId;
  final String action;
  final bool accepted;
  final String code;
  final String outcome;
  final String message;
}

String _normalizeAction(String value) {
  final normalized = value.trim().toLowerCase().replaceAll('-', '_');
  return normalized == 'refuse' ? 'decline' : normalized;
}
