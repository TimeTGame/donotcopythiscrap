import 'dart:async';

import 'package:flutter/material.dart';
import 'package:sharix_mobile/generated/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:sharix_mobile/src/auth/data/session_controller.dart';
import 'package:sharix_mobile/src/messaging/data/messaging_controller.dart';
import 'package:sharix_mobile/src/notifications/data/notification_controller.dart';
import 'package:sharix_mobile/src/notifications/data/notification_history_sync.dart';
import 'package:sharix_mobile/src/notifications/models/notification_models.dart';
import 'package:url_launcher/url_launcher.dart';

class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() =>
      _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  bool _unreadOnly = false;
  bool _refreshing = false;
  bool _prepared = false;
  bool _loadFailed = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _refresh());
  }

  Future<void> _refresh() async {
    if (_refreshing) return;
    setState(() {
      _refreshing = true;
      _loadFailed = false;
    });
    try {
      await ref.read(notificationHistorySyncProvider).synchronize();
      _prepared = true;
    } catch (_) {
      _prepared = true;
      _loadFailed = true;
    } finally {
      if (mounted) setState(() => _refreshing = false);
    }
  }

  Future<void> _open(AppNotification item) async {
    ref.read(notificationControllerProvider.notifier).markRead(item.id);
    final location = item.internalLocation;
    if (location != null && mounted) {
      context.push(location);
      return;
    }
    final webBaseUrl =
        ref.read(sessionControllerProvider).value?.manifest?.webUrl ?? '';
    final external = item.resolveExternalUri(webBaseUrl);
    if (external != null) {
      await launchUrl(external, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    final notifications = ref.watch(notificationControllerProvider);
    final messaging = ref.watch(messagingControllerProvider);
    final visible =
        _unreadOnly
            ? notifications.items
                .where((item) => !notifications.isRead(item.id))
                .toList(growable: false)
            : notifications.items;

    return RefreshIndicator(
      onRefresh: _refresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  AppLocalizations.of(context).notificationsTitle,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
              ),
              if (notifications.unreadCount > 0)
                TextButton(
                  onPressed:
                      () =>
                          ref
                              .read(notificationControllerProvider.notifier)
                              .markAllRead(),
                  child: Text(
                    AppLocalizations.of(context).notificationsReadAll,
                  ),
                ),
              IconButton(
                tooltip: AppLocalizations.of(context).notificationsRefresh,
                onPressed: _refreshing ? null : _refresh,
                icon:
                    _refreshing
                        ? const SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                        : const Icon(Icons.refresh),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '${_connectionLabel(context, messaging.connection)} • '
            '${AppLocalizations.of(context).notificationsUnreadCount(notifications.unreadCount)}',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 12),
          if (_loadFailed) ...[
            Card(
              color: Theme.of(context).colorScheme.errorContainer,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Text(
                  AppLocalizations.of(context).notificationsLoadFailed,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onErrorContainer,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],
          SegmentedButton<bool>(
            segments: [
              ButtonSegment(
                value: false,
                label: Text(AppLocalizations.of(context).notificationsAll),
              ),
              ButtonSegment(
                value: true,
                label: Text(AppLocalizations.of(context).notificationsUnread),
              ),
            ],
            selected: {_unreadOnly},
            onSelectionChanged:
                (value) => setState(() => _unreadOnly = value.first),
          ),
          const SizedBox(height: 16),
          if (!_prepared && _refreshing)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 48),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (visible.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Text(
                  _unreadOnly
                      ? AppLocalizations.of(context).notificationsNoneUnread
                      : AppLocalizations.of(context).notificationsNone,
                ),
              ),
            )
          else
            for (final item in visible)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _NotificationCard(
                  item: item,
                  read: notifications.isRead(item.id),
                  onTap: () => _open(item),
                ),
              ),
        ],
      ),
    );
  }
}

class _NotificationCard extends StatelessWidget {
  const _NotificationCard({
    required this.item,
    required this.read,
    required this.onTap,
  });

  final AppNotification item;
  final bool read;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final accent = switch (item.severity) {
      'error' => scheme.error,
      'warning' => scheme.tertiary,
      'success' => scheme.secondary,
      _ => scheme.primary,
    };
    final actionable = item.internalLocation != null || item.hasWebAction;
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () {
          if (!read || actionable) onTap();
        },
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 10,
                height: 10,
                margin: const EdgeInsets.only(top: 6),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: read ? scheme.outlineVariant : accent,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: read ? FontWeight.w500 : FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(item.body),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            DateFormat(
                              'dd.MM.yyyy HH:mm',
                            ).format(item.createdAt.toLocal()),
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ),
                        if (actionable)
                          Icon(
                            item.internalLocation != null
                                ? Icons.chevron_right
                                : Icons.open_in_new,
                            size: 18,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

String _connectionLabel(BuildContext context, String value) {
  final l10n = AppLocalizations.of(context);
  final normalized = value.toLowerCase();
  if (normalized.contains('authenticated'))
    return l10n.notificationsXmppConnected;
  if (normalized.contains('connect')) return l10n.notificationsXmppConnecting;
  return l10n.notificationsXmppDisconnected;
}
