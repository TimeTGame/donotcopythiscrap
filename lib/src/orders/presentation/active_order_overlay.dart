import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sharix_mobile/src/orders/presentation/order_detail_screen.dart';
import 'package:sharix_mobile/src/orders/presentation/order_providers.dart';

class ActiveOrderOverlay extends ConsumerStatefulWidget {
  const ActiveOrderOverlay({super.key, required this.orderId});

  final int orderId;

  @override
  ConsumerState<ActiveOrderOverlay> createState() => _ActiveOrderOverlayState();
}

class _ActiveOrderOverlayState extends ConsumerState<ActiveOrderOverlay>
    with WidgetsBindingObserver {
  Timer? _refreshTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refreshTimer = Timer.periodic(
      const Duration(seconds: 30),
      (_) => _refresh(),
    );
  }

  @override
  void didUpdateWidget(covariant ActiveOrderOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.orderId != widget.orderId) _refresh();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _refreshTimer?.cancel();
    super.dispose();
  }

  void _refresh() {
    ref.invalidate(orderDetailProvider(widget.orderId));
    ref.invalidate(activeProviderOrderProvider);
    ref.invalidate(ordersPageProvider);
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Theme.of(context).colorScheme.surface,
      child: SafeArea(
        child: Scaffold(
          appBar: AppBar(
            automaticallyImplyLeading: false,
            leading: const Icon(Icons.work_history_outlined),
            centerTitle: true,
            title: const Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Text('Активный заказ', textAlign: TextAlign.center),
                Text(
                  'Другие активные заказы временно недоступны',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 11),
                ),
              ],
            ),
            actions: [
              IconButton(
                tooltip: 'Обновить',
                onPressed: _refresh,
                icon: const Icon(Icons.refresh),
              ),
            ],
          ),
          body: OrderDetailScreen(orderId: widget.orderId),
        ),
      ),
    );
  }
}
