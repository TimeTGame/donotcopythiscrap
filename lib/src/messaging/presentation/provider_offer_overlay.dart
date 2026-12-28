import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sharix_mobile/generated/l10n/app_localizations.dart';
import 'package:sharix_mobile/src/core/utils/json.dart';
import 'package:sharix_mobile/src/messaging/data/messaging_controller.dart';
import 'package:sharix_mobile/src/messaging/models/order_action_models.dart';
import 'package:sharix_mobile/src/orders/presentation/order_action_labels.dart';

class ProviderOfferOverlay extends ConsumerWidget {
  const ProviderOfferOverlay({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final requests =
        ref
            .watch(messagingControllerProvider)
            .actionRequests
            .where(
              (request) =>
                  request.isFullscreenOffer &&
                  !request.responseSent &&
                  !request.isExpired,
            )
            .toList()
          ..sort((left, right) {
            final leftExpiry = left.expiresAt ?? DateTime(9999);
            final rightExpiry = right.expiresAt ?? DateTime(9999);
            return leftExpiry.compareTo(rightExpiry);
          });
    if (requests.isEmpty) return const SizedBox.shrink();
    return Positioned.fill(
      child: ProviderOfferScreen(
        key: ValueKey(requests.first.identityKey),
        request: requests.first,
        queuedCount: requests.length,
      ),
    );
  }
}

class ProviderOfferScreen extends ConsumerStatefulWidget {
  const ProviderOfferScreen({
    super.key,
    required this.request,
    required this.queuedCount,
  });

  final OrderActionRequest request;
  final int queuedCount;

  @override
  ConsumerState<ProviderOfferScreen> createState() =>
      _ProviderOfferScreenState();
}

class _ProviderOfferScreenState extends ConsumerState<ProviderOfferScreen> {
  Timer? _timer;
  late Duration _remaining;

  @override
  void initState() {
    super.initState();
    _remaining = _calculateRemaining();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      final remaining = _calculateRemaining();
      if (!mounted) return;
      if (remaining <= Duration.zero) {
        ref
            .read(messagingControllerProvider.notifier)
            .removeActionRequest(widget.request.identityKey);
        return;
      }
      setState(() => _remaining = remaining);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Duration _calculateRemaining() {
    final expiresAt = widget.request.expiresAt;
    if (expiresAt == null) return const Duration(minutes: 1);
    final value = expiresAt.difference(DateTime.now());
    return value.isNegative ? Duration.zero : value;
  }

  @override
  Widget build(BuildContext context) {
    final request = widget.request;
    final order = jsonMap(request.context['order']);
    final timing = jsonMap(request.context['timing']);
    final title = jsonString(order['title']);
    final serviceName = jsonString(order['service_name']);
    final addressStart = jsonString(order['address_start']);
    final addressFinish = jsonString(order['address_finish']);
    final price = order['predicted_price'];
    final plannedStart = jsonDate(timing['planned_start']);

    return PopScope(
      canPop: false,
      child: Material(
        color: Theme.of(context).colorScheme.surface,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.notifications_active_outlined,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        request.title.isEmpty ? 'Новый заказ' : request.title,
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                LinearProgressIndicator(
                  value:
                      request.expiresAt == null
                          ? null
                          : (_remaining.inMilliseconds /
                                  request.expiresAt!
                                      .difference(request.createdAt)
                                      .inMilliseconds
                                      .clamp(1, 1 << 31))
                              .clamp(0.0, 1.0)
                              .toDouble(),
                ),
                const SizedBox(height: 8),
                Text(
                  'Осталось ${_durationLabel(_remaining)}',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                if (widget.queuedCount > 1)
                  Text(
                    'В очереди ещё предложений: ${widget.queuedCount - 1}',
                    textAlign: TextAlign.center,
                  ),
                const SizedBox(height: 24),
                Expanded(
                  child: SingleChildScrollView(
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title.isEmpty
                                  ? 'Заказ №${request.orderId}'
                                  : title,
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                            if (serviceName.isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Text(serviceName),
                            ],
                            if (request.message.isNotEmpty) ...[
                              const SizedBox(height: 16),
                              Text(request.message),
                            ],
                            if (addressStart.isNotEmpty)
                              _OfferRow(
                                icon: Icons.trip_origin,
                                label: 'Начало',
                                value: addressStart,
                              ),
                            if (addressFinish.isNotEmpty)
                              _OfferRow(
                                icon: Icons.flag_outlined,
                                label: 'Завершение',
                                value: addressFinish,
                              ),
                            if (plannedStart != null)
                              _OfferRow(
                                icon: Icons.schedule,
                                label: 'Время',
                                value: _dateTimeLabel(plannedStart),
                              ),
                            if (price != null)
                              _OfferRow(
                                icon: Icons.payments_outlined,
                                label: 'Стоимость',
                                value: '$price ₽',
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                if (request.submitting) ...[
                  const Center(child: CircularProgressIndicator()),
                  const SizedBox(height: 8),
                  const Text(
                    'Ожидается подтверждение обработчика…',
                    textAlign: TextAlign.center,
                  ),
                ] else
                  Row(
                    children: [
                      if (request.alternativeAction.isNotEmpty)
                        Expanded(
                          child: OutlinedButton(
                            onPressed:
                                () => _respond(request.alternativeAction),
                            child: Text(
                              orderActionLabel(
                                AppLocalizations.of(context),
                                request.alternativeAction,
                              ),
                            ),
                          ),
                        ),
                      if (request.alternativeAction.isNotEmpty)
                        const SizedBox(width: 12),
                      Expanded(
                        child: FilledButton(
                          onPressed: () => _respond(request.requiredAction),
                          child: Text(
                            orderActionLabel(
                              AppLocalizations.of(context),
                              request.requiredAction,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _respond(String action) async {
    try {
      await ref
          .read(messagingControllerProvider.notifier)
          .sendOrderActionResponse(widget.request, action);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }
}

class _OfferRow extends StatelessWidget {
  const _OfferRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20),
          const SizedBox(width: 10),
          SizedBox(width: 90, child: Text(label)),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }
}

String _durationLabel(Duration value) {
  final seconds = value.inSeconds.clamp(0, 3599);
  final minutes = seconds ~/ 60;
  final remainder = seconds % 60;
  return '${minutes.toString().padLeft(2, '0')}:'
      '${remainder.toString().padLeft(2, '0')}';
}

String _dateTimeLabel(DateTime value) {
  final local = value.toLocal();
  String two(int item) => item.toString().padLeft(2, '0');
  return '${two(local.day)}.${two(local.month)}.${local.year} '
      '${two(local.hour)}:${two(local.minute)}';
}
