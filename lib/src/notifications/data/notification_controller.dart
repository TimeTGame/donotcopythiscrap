import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sharix_mobile/src/auth/data/session_controller.dart';
import 'package:sharix_mobile/src/core/runtime/runtime_config_controller.dart';
import 'package:sharix_mobile/src/messaging/models/messaging_models.dart';
import 'package:sharix_mobile/src/notifications/data/notification_local_store.dart';
import 'package:sharix_mobile/src/notifications/models/notification_models.dart';

final notificationLocalStoreProvider = Provider<NotificationLocalStore>(
  (ref) => NotificationLocalStore(),
);

final notificationControllerProvider =
    NotifierProvider<NotificationController, NotificationState>(
      NotificationController.new,
    );

class NotificationState {
  const NotificationState({
    this.items = const [],
    this.readIds = const {},
    this.initialized = false,
  });

  final List<AppNotification> items;
  final Set<String> readIds;
  final bool initialized;

  int get unreadCount =>
      items.where((item) => !readIds.contains(item.id)).length;
  bool isRead(String id) => readIds.contains(id);

  NotificationState copyWith({
    List<AppNotification>? items,
    Set<String>? readIds,
    bool? initialized,
  }) => NotificationState(
    items: items ?? this.items,
    readIds: readIds ?? this.readIds,
    initialized: initialized ?? this.initialized,
  );
}

class NotificationController extends Notifier<NotificationState> {
  static const _maxCached = 250;

  String _scope = 'service:0';
  Future<void> _writeTail = Future<void>.value();
  Future<void> _restoreFuture = Future<void>.value();

  @override
  NotificationState build() {
    final session = ref.watch(sessionControllerProvider).value;
    final userId = session?.bootstrap?.user.id ?? 0;
    final serviceCode = session?.manifest?.serviceCode.trim() ?? '';
    final baseUrl =
        ref.watch(runtimeConfigControllerProvider).value?.baseUrl.trim() ?? '';
    final serverScope = baseUrl.isEmpty ? 'server' : baseUrl;
    _scope =
        '$serverScope|${serviceCode.isEmpty ? "service" : serviceCode}:$userId';
    final restoreScope = _scope;
    _restoreFuture = _restore(restoreScope);
    unawaited(_restoreFuture);
    return const NotificationState();
  }

  Future<void> _restore(String restoreScope) async {
    final snapshot = await ref
        .read(notificationLocalStoreProvider)
        .read(restoreScope);
    if (restoreScope != _scope) return;
    state = NotificationState(
      items: mergeAppNotifications(
        state.items,
        snapshot.items,
        limit: _maxCached,
      ),
      readIds: {...snapshot.readIds, ...state.readIds},
      initialized: true,
    );
  }

  void ingestMessages(Iterable<ChatMessageModel> messages) {
    final parsed = <AppNotification>[];
    for (final message in messages) {
      final notification = notificationFromChatMessage(message);
      if (notification != null) parsed.add(notification);
    }
    if (parsed.isEmpty) return;
    final next = mergeAppNotifications(state.items, parsed, limit: _maxCached);
    if (_sameItems(state.items, next)) return;
    state = state.copyWith(items: next);
    _schedulePersist();
  }

  void markRead(String notificationId) {
    if (notificationId.isEmpty || state.readIds.contains(notificationId))
      return;
    state = state.copyWith(readIds: {...state.readIds, notificationId});
    _schedulePersist();
  }

  void markAllRead() {
    state = state.copyWith(
      readIds: {...state.readIds, ...state.items.map((item) => item.id)},
    );
    _schedulePersist();
  }

  void _schedulePersist() {
    final persistScope = _scope;
    final restore = _restoreFuture;
    final store = ref.read(notificationLocalStoreProvider);
    _writeTail = _writeTail.then((_) async {
      await restore;
      if (persistScope != _scope) return;
      await store.write(
        persistScope,
        items: List<AppNotification>.unmodifiable(state.items),
        readIds: Set<String>.unmodifiable(state.readIds),
      );
    });
  }

  bool _sameItems(List<AppNotification> left, List<AppNotification> right) {
    if (left.length != right.length) return false;
    for (var i = 0; i < left.length; i++) {
      if (left[i].id != right[i].id ||
          left[i].createdAt != right[i].createdAt ||
          left[i].title != right[i].title ||
          left[i].body != right[i].body) {
        return false;
      }
    }
    return true;
  }
}
