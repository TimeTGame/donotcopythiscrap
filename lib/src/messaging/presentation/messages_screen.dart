import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sharix_mobile/generated/l10n/app_localizations.dart';
import 'package:sharix_mobile/src/auth/data/session_controller.dart';
import 'package:sharix_mobile/src/app/work_access.dart';
import 'package:sharix_mobile/src/core/providers/base_providers.dart';
import 'package:sharix_mobile/src/core/presentation/async_widgets.dart';
import 'package:sharix_mobile/src/messaging/data/messaging_controller.dart';
import 'package:sharix_mobile/src/messaging/data/support_providers.dart';
import 'package:sharix_mobile/src/messaging/models/messaging_models.dart';
import 'package:sharix_mobile/src/messaging/models/support_models.dart';
import 'package:sharix_mobile/src/messaging/presentation/order_channels.dart';
import 'package:sharix_mobile/src/notifications/models/notification_models.dart';

class SupportScreen extends ConsumerStatefulWidget {
  const SupportScreen({super.key});

  @override
  ConsumerState<SupportScreen> createState() => _SupportScreenState();
}

class _SupportScreenState extends ConsumerState<SupportScreen> {
  String _preparedFingerprint = '';

  void _prepare(List<SupportConversation> conversations) {
    final fingerprint = conversations.map((item) => item.id).join('|');
    if (fingerprint == _preparedFingerprint) return;
    _preparedFingerprint = fingerprint;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref
          .read(messagingControllerProvider.notifier)
          .prepareConversations(conversations);
    });
  }

  Future<void> _refresh() async {
    _preparedFingerprint = '';
    ref.invalidate(supportConversationsProvider);
    final payload = await ref.read(supportConversationsProvider.future);
    if (!mounted) return;
    final diagnosticsEnabled =
        ref
            .read(sessionControllerProvider)
            .value
            ?.manifest
            ?.features['xmpp_diagnostics'] ==
        true;
    final diagnostics = _diagnosticConversations(
      payload.diagnostics,
      ref.read(messagingControllerProvider).diagnosticMessages,
    );
    await ref.read(messagingControllerProvider.notifier).prepareConversations([
      ...payload.rooms,
      ...payload.conversations,
      if (diagnosticsEnabled) ...diagnostics,
    ], forceHistory: true);
  }

  Widget? _ticketsTile(BuildContext context) {
    final manifest = ref.watch(sessionControllerProvider).value?.manifest;
    if (!ticketsAvailable(ref.watch(buildProfileProvider), manifest))
      return null;
    final l10n = AppLocalizations.of(context);
    return Card(
      child: ListTile(
        leading: const Icon(Icons.receipt_long_outlined),
        trailing: const Icon(Icons.chevron_right),
        title: Text(l10n.supportTickets),
        onTap: () => context.push('/support/tickets'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final session = ref.watch(sessionControllerProvider).value;
    final tickets = _ticketsTile(context);
    if (!supportChatAvailable(
      ref.watch(buildProfileProvider),
      session?.manifest,
      session?.bootstrap,
    )) {
      return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            l10n.supportTitle,
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          if (tickets != null) tickets,
          if (tickets == null) Text(l10n.supportChatUnavailable),
        ],
      );
    }
    final async = ref.watch(supportConversationsProvider);
    final messaging = ref.watch(messagingControllerProvider);
    final diagnosticsEnabled =
        ref
            .watch(sessionControllerProvider)
            .value
            ?.manifest
            ?.features['xmpp_diagnostics'] ==
        true;
    return RefreshIndicator(
      onRefresh: _refresh,
      child: async.when(
        loading:
            () => ListView(
              physics: AlwaysScrollableScrollPhysics(),
              children: [
                if (tickets != null) tickets,
                const SizedBox(height: 220),
                const Center(child: CircularProgressIndicator()),
              ],
            ),
        error:
            (error, stack) => ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              children: [
                if (tickets != null) tickets,
                ErrorPane(
                  error: error,
                  onRetry: () => ref.invalidate(supportConversationsProvider),
                ),
              ],
            ),
        data: (payload) {
          final diagnostics = _diagnosticConversations(
            payload.diagnostics,
            messaging.diagnosticMessages,
          );
          _prepare([
            ...payload.rooms,
            ...payload.conversations,
            if (diagnosticsEnabled) ...diagnostics,
          ]);
          return ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.supportTitle,
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                  ),
                  IconButton(
                    tooltip: l10n.supportRefresh,
                    onPressed: () async {
                      await _refresh();
                    },
                    icon: const Icon(Icons.refresh),
                  ),
                ],
              ),
              if (tickets != null) tickets,
              const SizedBox(height: 4),
              Text(
                _connectionLabel(messaging.connection, l10n),
                style: Theme.of(context).textTheme.bodySmall,
              ),
              if (!payload.available) ...[
                const SizedBox(height: 16),
                _InfoCard(
                  icon: Icons.chat_bubble_outline,
                  text:
                      payload.reason.isEmpty
                          ? l10n.supportChatUnavailable
                          : payload.reason,
                ),
              ] else ...[
                for (final warning in payload.warnings) ...[
                  const SizedBox(height: 12),
                  _InfoCard(icon: Icons.info_outline, text: warning),
                ],
                const SizedBox(height: 20),
                _ConversationSection(
                  title: l10n.supportRooms,
                  emptyText: l10n.supportRoomsEmpty,
                  conversations: payload.rooms,
                  messages: messaging.messages,
                ),
                const SizedBox(height: 24),
                _ConversationSection(
                  title: l10n.supportConversations,
                  emptyText: l10n.supportConversationsEmpty,
                  conversations: payload.conversations,
                  messages: messaging.messages,
                ),
                if (diagnosticsEnabled) ...[
                  const SizedBox(height: 24),
                  _ConversationSection(
                    title: l10n.supportDiagnostics,
                    emptyText: l10n.supportDiagnosticsEmpty,
                    conversations: diagnostics,
                    messages: messaging.diagnosticMessages,
                  ),
                ],
              ],
              const SizedBox(height: 32),
            ],
          );
        },
      ),
    );
  }
}

List<SupportConversation> _diagnosticConversations(
  List<SupportConversation> configured,
  List<ChatMessageModel> messages,
) {
  final byJid = <String, SupportConversation>{
    for (final conversation in configured)
      _bareJid(conversation.jid): conversation,
  };
  for (final message in messages) {
    final jid = _bareJid(message.roomJid);
    if (jid.isEmpty) continue;
    byJid.putIfAbsent(jid, () {
      final localpart = jid.split('@').first;
      final isLocation = localpart.endsWith('_order_location');
      return SupportConversation(
        id: 'diagnostic:$jid',
        kind: SupportConversationKind.direct,
        jid: jid,
        name: localpart,
        title: localpart,
        source: 'diagnostics',
        conversationType: 'diagnostics',
        diagnosticKind: isLocation ? 'order_location' : 'runtime',
        canSend: false,
      );
    });
  }
  final result = byJid.values.toList(growable: false);
  result.sort((left, right) {
    DateTime? latest(String jid) {
      DateTime? value;
      for (final message in messages) {
        if (_bareJid(message.roomJid) != _bareJid(jid)) continue;
        if (value == null || message.sentAt.isAfter(value)) {
          value = message.sentAt;
        }
      }
      return value;
    }

    final leftTime = latest(left.jid);
    final rightTime = latest(right.jid);
    if (leftTime != null || rightTime != null) {
      if (leftTime == null) return 1;
      if (rightTime == null) return -1;
      final byTime = rightTime.compareTo(leftTime);
      if (byTime != 0) return byTime;
    }
    return left.title.compareTo(right.title);
  });
  return result;
}

// Compatibility for older code and links that still refer to MessagesScreen.
class MessagesScreen extends SupportScreen {
  const MessagesScreen({super.key});
}

class _ConversationSection extends StatelessWidget {
  const _ConversationSection({
    required this.title,
    required this.emptyText,
    required this.conversations,
    required this.messages,
  });

  final String title;
  final String emptyText;
  final List<SupportConversation> conversations;
  final List<ChatMessageModel> messages;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        if (conversations.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Text(emptyText),
          )
        else
          Card(
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                for (var index = 0; index < conversations.length; index++) ...[
                  _ConversationTile(
                    conversation: conversations[index],
                    lastMessage: _lastMessage(
                      messages,
                      conversations[index].jid,
                    ),
                  ),
                  if (index != conversations.length - 1)
                    const Divider(height: 1),
                ],
              ],
            ),
          ),
      ],
    );
  }

  ChatMessageModel? _lastMessage(List<ChatMessageModel> values, String jid) {
    final normalized = _bareJid(jid);
    ChatMessageModel? result;
    for (final message in values) {
      if (_bareJid(message.roomJid) != normalized ||
          isStructuredNotificationBody(message.body)) {
        continue;
      }
      if (result == null || message.sentAt.isAfter(result.sentAt)) {
        result = message;
      }
    }
    return result;
  }
}

class _ConversationTile extends StatelessWidget {
  const _ConversationTile({required this.conversation, this.lastMessage});

  final SupportConversation conversation;
  final ChatMessageModel? lastMessage;

  @override
  Widget build(BuildContext context) {
    final message = lastMessage;
    final l10n = AppLocalizations.of(context);
    return ListTile(
      leading: CircleAvatar(
        child: Icon(
          conversation.isOrderLocationDiagnostic
              ? Icons.location_searching
              : conversation.source == 'diagnostics'
              ? Icons.bug_report_outlined
              : conversation.isEventsRoom
              ? Icons.settings_input_component_outlined
              : conversation.isRoom
              ? Icons.forum_outlined
              : conversation.source == 'support'
              ? Icons.support_agent
              : Icons.person_outline,
        ),
      ),
      title: Text(
        conversation.title,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Text(
        message == null
            ? conversation.jid
            : (message.outgoing
                ? l10n.supportYourMessage(message.body)
                : message.body),
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
      trailing:
          message == null
              ? const Icon(Icons.chevron_right)
              : Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    _timeLabel(
                      message.sentAt,
                      MaterialLocalizations.of(context),
                    ),
                    style: Theme.of(context).textTheme.labelSmall,
                  ),
                  const SizedBox(height: 4),
                  const Icon(Icons.chevron_right, size: 18),
                ],
              ),
      onTap: () {
        final location = Uri(
          path: '/support/chat',
          queryParameters: {
            'jid': conversation.jid,
            'title': conversation.title,
            'kind': conversation.isRoom ? 'room' : 'direct',
            'type': conversation.conversationType,
            'can_send': conversation.canSend ? '1' : '0',
          },
        );
        context.push(location.toString());
      },
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon),
            const SizedBox(width: 12),
            Expanded(child: Text(text)),
          ],
        ),
      ),
    );
  }
}

class OrderRoomsScreen extends ConsumerWidget {
  const OrderRoomsScreen({super.key, required this.orderId});
  final int orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      OrderChannelsList(orderId: orderId);
}

String _bareJid(String value) => value.trim().split('/').first.toLowerCase();

String _connectionLabel(String value, AppLocalizations l10n) {
  final normalized = value.toLowerCase();
  if (normalized.contains('authenticated') ||
      normalized.contains('connected')) {
    return l10n.supportChatConnected;
  }
  if (normalized.contains('error')) return l10n.supportChatError;
  return l10n.supportChatConnecting;
}

String _timeLabel(DateTime value, MaterialLocalizations l10n) {
  final now = DateTime.now();
  final local = value.toLocal();
  if (now.year == local.year &&
      now.month == local.month &&
      now.day == local.day) {
    return l10n.formatTimeOfDay(TimeOfDay.fromDateTime(local));
  }
  return l10n.formatShortDate(local);
}
