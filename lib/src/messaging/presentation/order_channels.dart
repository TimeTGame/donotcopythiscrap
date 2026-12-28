import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sharix_mobile/generated/l10n/app_localizations.dart';
import 'package:sharix_mobile/src/core/presentation/async_widgets.dart';
import 'package:sharix_mobile/src/messaging/data/messaging_controller.dart';
import 'package:sharix_mobile/src/messaging/data/support_providers.dart';
import 'package:sharix_mobile/src/messaging/models/support_models.dart';

class OrderChannelsCard extends ConsumerWidget {
  const OrderChannelsCard({super.key, required this.orderId});

  final int orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      _OrderChannelsPanel(orderId: orderId, compact: true);
}

class OrderChannelsList extends ConsumerWidget {
  const OrderChannelsList({super.key, required this.orderId});

  final int orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      _OrderChannelsPanel(orderId: orderId, compact: false);
}

class _OrderChannelsPanel extends ConsumerStatefulWidget {
  const _OrderChannelsPanel({required this.orderId, required this.compact});

  final int orderId;
  final bool compact;

  @override
  ConsumerState<_OrderChannelsPanel> createState() =>
      _OrderChannelsPanelState();
}

class _OrderChannelsPanelState extends ConsumerState<_OrderChannelsPanel> {
  String _preparedFingerprint = '';

  void _prepare(List<SupportConversation> channels) {
    final rooms = channels.where((item) => item.isRoom).toList(growable: false);
    final fingerprint = rooms.map((item) => item.id).join('|');
    if (fingerprint == _preparedFingerprint) return;
    _preparedFingerprint = fingerprint;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || rooms.isEmpty) return;
      ref
          .read(messagingControllerProvider.notifier)
          .prepareConversations(rooms);
    });
  }

  Future<void> _refresh() async {
    _preparedFingerprint = '';
    ref.invalidate(orderChannelsProvider(widget.orderId));
    await ref.read(orderChannelsProvider(widget.orderId).future);
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(orderChannelsProvider(widget.orderId));
    if (widget.compact) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Icon(Icons.forum_outlined),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      AppLocalizations.of(context).orderChatsTitle,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  IconButton(
                    onPressed: _refresh,
                    icon: const Icon(Icons.refresh),
                  ),
                ],
              ),
              async.when(
                loading: () => const LinearProgressIndicator(),
                error:
                    (error, stack) =>
                        ErrorPane(error: error, onRetry: _refresh),
                data: (channels) {
                  _prepare(channels);
                  if (channels.isEmpty) {
                    return Text(AppLocalizations.of(context).orderChatsEmpty);
                  }
                  return Column(
                    children: [
                      for (final channel in channels)
                        _OrderChannelTile(
                          orderId: widget.orderId,
                          channel: channel,
                        ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _refresh,
      child: async.when(
        loading: () => const LoadingPane(),
        error:
            (error, stack) => ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              children: [ErrorPane(error: error, onRetry: _refresh)],
            ),
        data: (channels) {
          _prepare(channels);
          return ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                AppLocalizations.of(context).orderChatsTitle,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 12),
              if (channels.isEmpty)
                Text(AppLocalizations.of(context).orderChatsEmpty)
              else
                Card(
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    children: [
                      for (var index = 0; index < channels.length; index++) ...[
                        _OrderChannelTile(
                          orderId: widget.orderId,
                          channel: channels[index],
                        ),
                        if (index != channels.length - 1)
                          const Divider(height: 1),
                      ],
                    ],
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _OrderChannelTile extends StatelessWidget {
  const _OrderChannelTile({required this.orderId, required this.channel});

  final int orderId;
  final SupportConversation channel;

  @override
  Widget build(BuildContext context) {
    final icon = switch (channel.conversationType) {
      'order_location' => Icons.location_on_outlined,
      'events' => Icons.timeline_outlined,
      'provider_support' || 'support' => Icons.support_agent,
      _ => Icons.chat_bubble_outline,
    };
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon),
      title: Text(channel.title),
      subtitle: channel.isAuxiliary ? null : Text(channel.jid),
      trailing: const Icon(Icons.chevron_right),
      onTap: () {
        if (channel.isOrderLocation) {
          context.push('/orders/$orderId/map');
          return;
        }
        if (channel.isEventsRoom) {
          context.push('/orders/$orderId/events');
          return;
        }
        context.push('/orders/$orderId/chat/${channel.conversationType}');
      },
    );
  }
}
