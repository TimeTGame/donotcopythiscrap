import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sharix_mobile/generated/l10n/app_localizations.dart';
import 'package:sharix_mobile/src/core/presentation/async_widgets.dart';
import 'package:sharix_mobile/src/messaging/data/messaging_controller.dart';
import 'package:sharix_mobile/src/messaging/data/support_providers.dart';
import 'package:sharix_mobile/src/messaging/models/messaging_models.dart';
import 'package:sharix_mobile/src/notifications/models/notification_models.dart';

class OrderChatScreen extends ConsumerWidget {
  const OrderChatScreen({
    super.key,
    required this.orderId,
    required this.roomType,
  });

  final int orderId;
  final String roomType;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(orderSupportRoomsProvider(orderId));
    return async.when(
      loading: () => const LoadingPane(),
      error:
          (error, stack) => ErrorPane(
            error: error,
            onRetry: () => ref.invalidate(orderSupportRoomsProvider(orderId)),
          ),
      data: (rooms) {
        final matches = rooms.where(
          (room) => room.conversationType == roomType,
        );
        if (matches.isEmpty) {
          return ErrorPane(
            error: StateError(
              AppLocalizations.of(context).orderChatNotReady(roomType),
            ),
            onRetry: () => ref.invalidate(orderSupportRoomsProvider(orderId)),
          );
        }
        final room = matches.first;
        return ChatScreen.conversation(
          conversationJid: room.jid,
          conversationTitle: room.title,
          conversationKind: 'room',
          canSend: room.canSend,
          roomType: room.conversationType,
        );
      },
    );
  }
}

class ChatScreen extends ConsumerStatefulWidget {
  const ChatScreen.conversation({
    super.key,
    required this.conversationJid,
    required this.conversationTitle,
    required this.conversationKind,
    required this.canSend,
    this.roomType,
  });

  final String conversationJid;
  final String? conversationTitle;
  final String? roomType;
  final String conversationKind;
  final bool canSend;

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  final _controller = TextEditingController();
  late final String jid;
  late final String title;
  late final String roomName;
  late final String conversationType;
  late final bool isRoom;
  late final bool canSend;

  bool get eventsRoom => conversationType == 'events';
  bool get diagnosticsConversation => conversationType == 'diagnostics';

  @override
  void initState() {
    super.initState();
    jid = _bareJid(widget.conversationJid);
    title =
        widget.conversationTitle?.trim().isNotEmpty == true
            ? widget.conversationTitle!.trim()
            : jid;
    roomName = jid.split('@').first;
    conversationType = widget.roomType ?? '';
    isRoom = widget.conversationKind != 'direct';
    canSend =
        widget.canSend &&
        conversationType != 'events' &&
        conversationType != 'diagnostics';

    Future.microtask(() async {
      final controller = ref.read(messagingControllerProvider.notifier);
      try {
        await controller.connect();
        if (diagnosticsConversation) return;
        if (isRoom) await controller.join(jid);
        await controller.requestHistory(jid);
      } catch (_) {
        // Keep the live dialog usable when connect/join/MAM fails. The
        // controller records the per-conversation history error when MAM ran.
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _refreshHistory() async {
    final controller = ref.read(messagingControllerProvider.notifier);
    try {
      await controller.connect();
      if (diagnosticsConversation) return;
      if (isRoom) await controller.join(jid);
      await controller.requestHistory(jid, force: true);
    } catch (_) {
      // The controller exposes the per-conversation error state in the UI.
    }
  }

  Future<void> _send() async {
    final text = _controller.text.trim();
    if (text.isEmpty || !canSend) return;
    final controller = ref.read(messagingControllerProvider.notifier);
    try {
      if (isRoom) {
        await controller.sendGroup(jid, text);
      } else {
        await controller.sendDirect(jid, text);
      }
      _controller.clear();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Не удалось отправить сообщение.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(messagingControllerProvider);
    final sourceMessages =
        diagnosticsConversation ? state.diagnosticMessages : state.messages;
    final messages = sourceMessages
        .where(
          (message) =>
              _bareJid(message.roomJid) == jid &&
              !isStructuredNotificationBody(message.body),
        )
        .toList(growable: false);
    final history = state.historyFor(jid);
    return Column(
      children: [
        Material(
          color: Theme.of(context).colorScheme.surfaceContainerLow,
          child: ListTile(
            title: Text(title),
            subtitle: Text('${_connectionLabel(state.connection)} • $jid'),
            leading: Icon(
              diagnosticsConversation &&
                      jid.split('@').first.endsWith('_order_location')
                  ? Icons.location_searching
                  : diagnosticsConversation
                  ? Icons.bug_report_outlined
                  : eventsRoom
                  ? Icons.settings_input_component_outlined
                  : isRoom
                  ? Icons.forum_outlined
                  : Icons.person_outline,
            ),
            trailing:
                history.isLoading
                    ? const SizedBox.square(
                      dimension: 22,
                      child: CircularProgressIndicator(strokeWidth: 2.5),
                    )
                    : IconButton(
                      tooltip: 'Обновить историю',
                      onPressed: _refreshHistory,
                      icon: const Icon(Icons.refresh),
                    ),
          ),
        ),
        if (history.hasError)
          Material(
            color: Theme.of(context).colorScheme.errorContainer,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: Row(
                children: [
                  const Icon(Icons.sync_problem_outlined, size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      history.errorMessage.isEmpty
                          ? 'Не удалось обновить историю сообщений.'
                          : history.errorMessage,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                  TextButton(
                    onPressed: _refreshHistory,
                    child: const Text('Повторить'),
                  ),
                ],
              ),
            ),
          ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _refreshHistory,
            child:
                messages.isEmpty
                    ? ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: [
                        const SizedBox(height: 180),
                        if (history.isLoading) ...[
                          const Center(child: CircularProgressIndicator()),
                          const SizedBox(height: 12),
                          const Center(child: Text('Загрузка сообщений…')),
                        ] else
                          Center(
                            child: Text(
                              diagnosticsConversation
                                  ? (jid
                                          .split('@')
                                          .first
                                          .endsWith('_order_location')
                                      ? 'События геолокации пока не поступали'
                                      : 'События от обработчика пока не поступали')
                                  : eventsRoom
                                  ? 'Технические события пока не поступали'
                                  : 'Сообщений пока нет',
                            ),
                          ),
                      ],
                    )
                    : ListView.builder(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.all(12),
                      itemCount: messages.length,
                      itemBuilder: (context, index) {
                        final message = messages[index];
                        final event =
                            eventsRoom
                                ? TechnicalOrderEvent.tryParse(message.body)
                                : null;
                        final diagnosticBody =
                            diagnosticsConversation
                                ? _prettyJson(message.body)
                                : null;
                        return Align(
                          alignment:
                              message.outgoing
                                  ? Alignment.centerRight
                                  : Alignment.centerLeft,
                          child: Card(
                            color:
                                message.outgoing
                                    ? Theme.of(
                                      context,
                                    ).colorScheme.primaryContainer
                                    : null,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 10,
                              ),
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(
                                  maxWidth: 320,
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    if ((isRoom || diagnosticsConversation) &&
                                        !message.outgoing) ...[
                                      Text(
                                        _senderLabel(message.from),
                                        style:
                                            Theme.of(
                                              context,
                                            ).textTheme.labelSmall,
                                      ),
                                      const SizedBox(height: 3),
                                    ],
                                    Text(
                                      diagnosticBody ??
                                          (event?.isValid == true
                                              ? '${event!.event}\n${const JsonEncoder.withIndent('  ').convert(event.payload)}'
                                              : message.body),
                                    ),
                                    if (diagnosticsConversation) ...[
                                      const SizedBox(height: 6),
                                      Text(
                                        'direction: ${message.outgoing ? 'outgoing' : 'incoming'}\n'
                                        'delivery: ${message.deliveryState.name}\n'
                                        'id: ${message.id}\n'
                                        'from: ${message.from}\n'
                                        'sender: ${message.senderJid}\n'
                                        'archive: ${message.archived}',
                                        style:
                                            Theme.of(
                                              context,
                                            ).textTheme.labelSmall,
                                      ),
                                    ],
                                    const SizedBox(height: 4),
                                    Align(
                                      alignment: Alignment.centerRight,
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(
                                            _messageTimeLabel(message.sentAt),
                                            style:
                                                Theme.of(
                                                  context,
                                                ).textTheme.labelSmall,
                                          ),
                                          if (message.outgoing) ...[
                                            const SizedBox(width: 5),
                                            _DeliveryIndicator(
                                              message: message,
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
          ),
        ),
        if (canSend)
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      minLines: 1,
                      maxLines: 4,
                      decoration: const InputDecoration(hintText: 'Сообщение'),
                      onSubmitted: (_) => _send(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    onPressed: _send,
                    icon: const Icon(Icons.send),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

String _prettyJson(String source) {
  try {
    final value = jsonDecode(source);
    return const JsonEncoder.withIndent('  ').convert(value);
  } catch (_) {
    return source;
  }
}

class _DeliveryIndicator extends StatelessWidget {
  const _DeliveryIndicator({required this.message});

  final ChatMessageModel message;

  @override
  Widget build(BuildContext context) {
    return switch (message.deliveryState) {
      ChatMessageDeliveryState.sending => const SizedBox.square(
        dimension: 11,
        child: CircularProgressIndicator(strokeWidth: 1.5),
      ),
      ChatMessageDeliveryState.failed => Icon(
        Icons.error_outline,
        size: 15,
        color: Theme.of(context).colorScheme.error,
      ),
      ChatMessageDeliveryState.confirmed => const Icon(
        Icons.done_all,
        size: 15,
      ),
      ChatMessageDeliveryState.sent => const Icon(Icons.done, size: 15),
      ChatMessageDeliveryState.received => const SizedBox.shrink(),
    };
  }
}

String _bareJid(String value) => value.trim().split('/').first.toLowerCase();

String _senderLabel(String value) {
  final full = value.trim();
  if (full.contains('/')) {
    final nick = full.split('/').last.trim();
    if (nick.isNotEmpty) return nick;
  }
  return _bareJid(full).split('@').first;
}

String _connectionLabel(String value) {
  final normalized = value.toLowerCase();
  if (normalized.contains('authenticated') ||
      normalized.contains('connected')) {
    return 'Подключено';
  }
  if (normalized.contains('error')) return 'Ошибка подключения';
  return 'Подключение';
}

String _messageTimeLabel(DateTime value) {
  final local = value.toLocal();
  return '${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
}
