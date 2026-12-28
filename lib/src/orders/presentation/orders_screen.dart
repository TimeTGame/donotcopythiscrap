import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sharix_mobile/src/core/presentation/async_widgets.dart';
import 'package:sharix_mobile/src/orders/models/order_models.dart';
import 'package:sharix_mobile/src/orders/presentation/order_providers.dart';

class OrdersScreen extends ConsumerWidget {
  const OrdersScreen({
    super.key,
    required this.scope,
    required this.title,
    this.secondaryScope,
  });
  final String scope;
  final String title;
  final String? secondaryScope;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (secondaryScope != null) {
      return DefaultTabController(
        length: 2,
        child: Column(
          children: [
            const TabBar(tabs: [Tab(text: 'Текущие'), Tab(text: 'История')]),
            Expanded(
              child: TabBarView(
                children: [
                  _OrderList(scope: scope),
                  _OrderList(scope: secondaryScope!),
                ],
              ),
            ),
          ],
        ),
      );
    }
    return _OrderList(scope: scope);
  }
}

class _OrderList extends ConsumerWidget {
  const _OrderList({required this.scope});
  final String scope;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(ordersPageProvider(scope));
    return RefreshIndicator(
      onRefresh: () async => ref.invalidate(ordersPageProvider(scope)),
      child: async.when(
        loading:
            () => ListView(
              children: const [SizedBox(height: 240, child: LoadingPane())],
            ),
        error:
            (error, stack) => ListView(
              children: [
                SizedBox(
                  height: 320,
                  child: ErrorPane(
                    error: error,
                    onRetry: () => ref.invalidate(ordersPageProvider(scope)),
                  ),
                ),
              ],
            ),
        data: (page) {
          if (page.results.isEmpty) {
            return ListView(
              children: const [
                SizedBox(
                  height: 280,
                  child: Center(child: Text('Заказов пока нет')),
                ),
              ],
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: page.results.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder:
                (context, index) => OrderCard(order: page.results[index]),
          );
        },
      ),
    );
  }
}

class OrderCard extends StatelessWidget {
  const OrderCard({super.key, required this.order});
  final OrderModel order;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.push('/orders/${order.id}'),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      order.title,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  Chip(
                    label: Text(
                      order.statusName.isEmpty
                          ? order.statusCode
                          : order.statusName,
                    ),
                  ),
                ],
              ),
              if (order.service.name.isNotEmpty) Text(order.service.name),
              if (order.addressStart.isNotEmpty ||
                  order.addressFinish.isNotEmpty) ...[
                const SizedBox(height: 10),
                Row(
                  children: [
                    const Icon(Icons.route_outlined, size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '${order.addressStart} → ${order.addressFinish}',
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 10),
              Row(
                children: [
                  Text(
                    '№${order.id}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const Spacer(),
                  if (order.price != null)
                    Text(
                      '${order.price} ₽',
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
