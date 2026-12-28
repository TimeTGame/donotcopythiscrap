import 'dart:convert';

import 'package:sharix_mobile/src/core/utils/json.dart';
import 'package:sharix_mobile/src/messaging/models/messaging_models.dart';

class AppNotification {
  const AppNotification({
    required this.id,
    required this.event,
    required this.createdAt,
    required this.title,
    required this.body,
    required this.severity,
    required this.entity,
    required this.action,
    required this.sourceJid,
  });

  factory AppNotification.fromJson(
    Map<String, dynamic> json, {
    String sourceJid = '',
    DateTime? fallbackCreatedAt,
  }) {
    return AppNotification(
      id: jsonString(json['notification_id']),
      event: jsonString(json['event']),
      createdAt:
          jsonDate(json['created_at']) ?? fallbackCreatedAt ?? DateTime.now(),
      title: jsonString(json['title']),
      body: jsonString(json['body']),
      severity: jsonString(json['severity'], 'info').toLowerCase(),
      entity: jsonMap(json['entity']),
      action: jsonMap(json['action']),
      sourceJid: sourceJid,
    );
  }

  final String id;
  final String event;
  final DateTime createdAt;
  final String title;
  final String body;
  final String severity;
  final Map<String, dynamic> entity;
  final Map<String, dynamic> action;
  final String sourceJid;

  bool get isValid =>
      id.isNotEmpty && event.isNotEmpty && title.isNotEmpty && body.isNotEmpty;

  String? get internalLocation {
    final raw = firstNonEmpty([
      action['path'],
      action['route'],
      action['location'],
    ]);
    if (raw != null) {
      final uri = Uri.tryParse(raw.trim());
      if (uri != null &&
          !uri.hasScheme &&
          !uri.hasAuthority &&
          uri.path.startsWith('/')) {
        return uri.toString();
      }
    }
    final entityType = jsonString(entity['type']).toLowerCase();
    final entityId = jsonString(entity['id']);
    if (entityType == 'order' && int.tryParse(entityId) != null) {
      if (event.toLowerCase().startsWith('order.stage.')) {
        return '/orders/$entityId/execution';
      }
      return '/orders/$entityId';
    }
    return null;
  }

  String? get webAction {
    final raw = firstNonEmpty([action['url'], action['href']]);
    if (raw == null) return null;
    final value = raw.trim();
    final uri = Uri.tryParse(value);
    if (uri == null) return null;
    if (uri.hasScheme || uri.hasAuthority) {
      return (uri.scheme == 'https' || uri.scheme == 'http') ? value : null;
    }
    return uri.path.startsWith('/') ? value : null;
  }

  bool get hasWebAction => webAction != null;

  Uri? resolveExternalUri(String webBaseUrl) {
    final value = webAction;
    if (value == null) return null;
    final uri = Uri.tryParse(value);
    if (uri == null) return null;
    if (uri.hasScheme) return uri;

    final base = Uri.tryParse(webBaseUrl.trim());
    if (base == null ||
        !(base.scheme == 'https' || base.scheme == 'http') ||
        !base.hasAuthority) {
      return null;
    }
    return base.resolveUri(uri);
  }

  Map<String, dynamic> toJson() => {
    'notification_id': id,
    'event': event,
    'created_at': createdAt.toUtc().toIso8601String(),
    'title': title,
    'body': body,
    'severity': severity,
    if (entity.isNotEmpty) 'entity': entity,
    if (action.isNotEmpty) 'action': action,
    if (sourceJid.isNotEmpty) '_source_jid': sourceJid,
  };
}

AppNotification? parseStructuredNotificationBody(
  String body, {
  String sourceJid = '',
  DateTime? fallbackCreatedAt,
}) {
  try {
    final decoded = jsonDecode(body);
    if (decoded is! Map) return null;
    final json = Map<String, dynamic>.from(decoded);
    if (jsonString(json['type']).toLowerCase() != 'notification' ||
        jsonInt(json['version']) != 1) {
      return null;
    }
    final notification = AppNotification.fromJson(
      json,
      sourceJid: sourceJid,
      fallbackCreatedAt: fallbackCreatedAt,
    );
    return notification.isValid ? notification : null;
  } catch (_) {
    return null;
  }
}

AppNotification? notificationFromChatMessage(ChatMessageModel message) =>
    parseStructuredNotificationBody(
      message.body,
      sourceJid: message.roomJid,
      fallbackCreatedAt: message.sentAt,
    );

bool isStructuredNotificationBody(String body) {
  try {
    final decoded = jsonDecode(body);
    return decoded is Map &&
        jsonString(decoded['type']).toLowerCase() == 'notification';
  } catch (_) {
    return false;
  }
}

List<AppNotification> mergeAppNotifications(
  Iterable<AppNotification> current,
  Iterable<AppNotification> incoming, {
  int limit = 250,
}) {
  final byId = <String, AppNotification>{};
  for (final item in [...current, ...incoming]) {
    if (!item.isValid) continue;
    final existing = byId[item.id];
    if (existing == null || item.createdAt.isAfter(existing.createdAt)) {
      byId[item.id] = item;
    }
  }
  final result =
      byId.values.toList()..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  return result.take(limit).toList(growable: false);
}
