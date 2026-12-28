import 'package:flutter/material.dart';
import 'package:sharix_mobile/generated/l10n/app_localizations.dart';
import 'package:sharix_mobile/src/messaging/models/order_action_models.dart';
import 'package:sharix_mobile/src/orders/models/order_models.dart';
import 'package:sharix_mobile/src/orders/presentation/order_action_labels.dart';

Future<String?> showOrderActionPrompt(
  BuildContext context, {
  required OrderActionRequest request,
  required OrderModel order,
}) {
  return showDialog<String>(
    context: context,
    barrierDismissible: false,
    builder:
        (context) => AlertDialog(
          title: Text(
            request.title.isEmpty ? 'Действие по заказу' : request.title,
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  order.title,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 4),
                Text('Заказ №${order.id} • ${order.service.name}'),
                if (request.message.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(request.message),
                ],
                if (order.addressStart.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  _PromptRow(
                    icon: Icons.trip_origin,
                    label: 'Начало',
                    value: order.addressStart,
                  ),
                ],
                if (order.addressFinish.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  _PromptRow(
                    icon: Icons.flag_outlined,
                    label: 'Завершение',
                    value: order.addressFinish,
                  ),
                ],
                if (order.plannedStart != null) ...[
                  const SizedBox(height: 8),
                  _PromptRow(
                    icon: Icons.schedule,
                    label: 'Время',
                    value: _dateTimeLabel(order.plannedStart!),
                  ),
                ],
                if (order.price?.isNotEmpty == true) ...[
                  const SizedBox(height: 8),
                  _PromptRow(
                    icon: Icons.payments_outlined,
                    label: 'Стоимость',
                    value: '${order.price} ₽',
                  ),
                ],
                if (request.attemptsTotal > 1) ...[
                  const SizedBox(height: 12),
                  Text(
                    'Попытка ${request.attempt} из ${request.attemptsTotal}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ],
            ),
          ),
          actions: [
            if (request.alternativeAction.isNotEmpty)
              TextButton(
                onPressed:
                    () => Navigator.pop(context, request.alternativeAction),
                child: Text(
                  orderActionLabel(
                    AppLocalizations.of(context),
                    request.alternativeAction,
                  ),
                ),
              ),
            FilledButton(
              onPressed: () => Navigator.pop(context, request.requiredAction),
              child: Text(
                orderActionLabel(
                  AppLocalizations.of(context),
                  request.requiredAction,
                ),
              ),
            ),
          ],
        ),
  );
}

String _dateTimeLabel(DateTime value) {
  final local = value.toLocal();
  String two(int item) => item.toString().padLeft(2, '0');
  return '${two(local.day)}.${two(local.month)}.${local.year} '
      '${two(local.hour)}:${two(local.minute)}';
}

class _PromptRow extends StatelessWidget {
  const _PromptRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18),
        const SizedBox(width: 8),
        SizedBox(width: 78, child: Text(label)),
        Expanded(child: Text(value)),
      ],
    );
  }
}
