import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sharix_mobile/src/messaging/data/messaging_controller.dart';
import 'package:sharix_mobile/src/messaging/data/support_providers.dart';
import 'package:sharix_mobile/src/notifications/data/notification_controller.dart';

final notificationHistorySyncProvider = Provider<NotificationHistorySync>(
  NotificationHistorySync.new,
);

/// Best-effort XMPP/MAM catch-up for the mobile Notification Center.
///
/// Push is only a wake/navigation hint. Notification history remains XMPP/MAM,
/// so startup/resume/reconnect and manual refresh all use this same path.
class NotificationHistorySync {
  NotificationHistorySync(this.ref);

  final Ref ref;
  Future<void>? _inFlight;

  Future<void> synchronize() {
    final active = _inFlight;
    if (active != null) return active;
    late final Future<void> request;
    request = _synchronize().whenComplete(() {
      if (identical(_inFlight, request)) _inFlight = null;
    });
    _inFlight = request;
    return request;
  }

  Future<void> _synchronize() async {
    if (!ref.read(runtimeXmppConfigProvider).enabled) return;
    final messaging = ref.read(messagingControllerProvider.notifier);
    await messaging.connect();
    try {
      final payload = await ref.read(supportConversationsProvider.future);
      await messaging.requestNotificationHistory([
        ...payload.orderChannels,
        ...payload.rooms,
      ]);
    } catch (_) {
      // Conversation discovery is not required for personal MAM. Keep catch-up
      // useful even if the HTTP support surface is temporarily unavailable.
      await messaging.requestPersonalHistory();
    }
    ref
        .read(notificationControllerProvider.notifier)
        .ingestMessages(ref.read(messagingControllerProvider).messages);
  }
}
