import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:sharix_mobile/src/core/presentation/async_widgets.dart';
import 'package:sharix_mobile/src/orders/models/order_models.dart';
import 'package:sharix_mobile/src/orders/presentation/order_providers.dart';

class OrderEventsScreen extends ConsumerWidget {
  const OrderEventsScreen({super.key, required this.orderId});

  final int orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = orderEventsProvider(orderId);
    final async = ref.watch(provider);
    return async.when(
      loading: () => const LoadingPane(label: 'Загрузка хода заказа…'),
      error:
          (error, stack) =>
              ErrorPane(error: error, onRetry: () => ref.invalidate(provider)),
      data:
          (events) => RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(provider);
              await ref.read(provider.future);
            },
            child:
                events.isEmpty
                    ? _EmptyOrderEvents(orderId: orderId)
                    : ListView.builder(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                      itemCount: events.length + 1,
                      itemBuilder: (context, index) {
                        if (index == 0) {
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: Text(
                              'Заказ №$orderId',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                          );
                        }
                        final eventIndex = index - 1;
                        return _OrderEventTile(
                          event: events[eventIndex],
                          last: eventIndex == events.length - 1,
                        );
                      },
                    ),
          ),
    );
  }
}

class _EmptyOrderEvents extends StatelessWidget {
  const _EmptyOrderEvents({required this.orderId});

  final int orderId;

  @override
  Widget build(BuildContext context) => ListView(
    physics: const AlwaysScrollableScrollPhysics(),
    padding: const EdgeInsets.all(32),
    children: [
      const SizedBox(height: 96),
      const Icon(Icons.timeline_outlined, size: 56),
      const SizedBox(height: 16),
      Text(
        'Ход заказа №$orderId пока пуст.',
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.titleMedium,
      ),
      const SizedBox(height: 8),
      const Text(
        'События появятся здесь после изменений в связанном тикете.',
        textAlign: TextAlign.center,
      ),
    ],
  );
}

class _OrderEventTile extends StatelessWidget {
  const _OrderEventTile({required this.event, required this.last});

  final OrderEvent event;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final author = event.author?.label ?? 'Система';
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 32,
            child: Column(
              children: [
                Icon(
                  event.author == null
                      ? Icons.settings_outlined
                      : Icons.account_circle_outlined,
                  size: 22,
                ),
                if (!last)
                  Expanded(
                    child: Container(
                      width: 2,
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      color: theme.dividerColor,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            author,
                            style: theme.textTheme.titleSmall,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          _dateLabel(event.date),
                          style: theme.textTheme.bodySmall,
                          textAlign: TextAlign.right,
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    SelectableText(
                      event.body.isEmpty ? 'Описание отсутствует' : event.body,
                      style:
                          event.body.isEmpty
                              ? theme.textTheme.bodyMedium?.copyWith(
                                fontStyle: FontStyle.italic,
                              )
                              : theme.textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _dateLabel(DateTime? value) {
    if (value == null) return 'Время не указано';
    return DateFormat('dd.MM.yyyy HH:mm').format(value.toLocal());
  }
}
