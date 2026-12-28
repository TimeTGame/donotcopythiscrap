import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sharix_mobile/src/core/presentation/async_widgets.dart';
import 'package:sharix_mobile/src/payments/models/payment_models.dart';
import 'package:sharix_mobile/src/payments/presentation/payment_providers.dart';

class ProviderEarningsScreen extends ConsumerStatefulWidget {
  const ProviderEarningsScreen({super.key});

  @override
  ConsumerState<ProviderEarningsScreen> createState() =>
      _ProviderEarningsScreenState();
}

class _ProviderEarningsScreenState
    extends ConsumerState<ProviderEarningsScreen> {
  String? _selectedPositionId;

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(providerEarningsProvider(_selectedPositionId));
    return async.when(
      loading: () => const LoadingPane(),
      error:
          (error, stack) => ErrorPane(
            error: error,
            onRetry:
                () => ref.invalidate(
                  providerEarningsProvider(_selectedPositionId),
                ),
          ),
      data:
          (payload) => RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(providerEarningsProvider(_selectedPositionId));
              await ref.read(
                providerEarningsProvider(_selectedPositionId).future,
              );
            },
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              children: [
                if (!payload.enabled)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(
                        payload.message.isEmpty
                            ? 'Данные о заработке недоступны.'
                            : payload.message,
                      ),
                    ),
                  )
                else ...[
                  if (payload.positions.length > 1)
                    DropdownButtonFormField<String>(
                      initialValue: _effectivePosition(payload),
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Исполнительская позиция',
                        border: OutlineInputBorder(),
                      ),
                      items: [
                        for (final position in payload.positions)
                          DropdownMenuItem(
                            value: position.id,
                            child: Text(
                              position.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                      onChanged: (value) {
                        if (value != null) {
                          setState(() => _selectedPositionId = value);
                        }
                      },
                    )
                  else if (payload.positions.isNotEmpty)
                    Text(
                      payload.positions.first.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  const SizedBox(height: 16),
                  _SummaryGrid(
                    summary: payload.summary,
                    currencySymbol: payload.currencySymbol,
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'Начисления по заказам',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 8),
                  if (payload.entries.isEmpty)
                    const Card(
                      child: Padding(
                        padding: EdgeInsets.all(16),
                        child: Text('Начислений по этой позиции пока нет.'),
                      ),
                    )
                  else
                    for (final entry in payload.entries)
                      _EarningsEntryTile(
                        entry: entry,
                        currencySymbol: payload.currencySymbol,
                      ),
                ],
              ],
            ),
          ),
    );
  }

  String? _effectivePosition(ProviderEarningsPayload payload) {
    final requested = _selectedPositionId;
    if (requested != null &&
        payload.positions.any((item) => item.id == requested)) {
      return requested;
    }
    if (payload.selectedPositionId.isNotEmpty &&
        payload.positions.any(
          (item) => item.id == payload.selectedPositionId,
        )) {
      return payload.selectedPositionId;
    }
    return payload.positions.isEmpty ? null : payload.positions.first.id;
  }
}

class _SummaryGrid extends StatelessWidget {
  const _SummaryGrid({required this.summary, required this.currencySymbol});

  final ProviderEarningsSummary summary;
  final String currencySymbol;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 12,
    runSpacing: 12,
    children: [
      _SummaryCard(
        label: 'Заработано',
        value: summary.earned,
        currencySymbol: currencySymbol,
      ),
      _SummaryCard(
        label: 'Ожидается',
        value: summary.pending,
        currencySymbol: currencySymbol,
      ),
      _SummaryCard(
        label: 'Доступно',
        value: summary.available,
        currencySymbol: currencySymbol,
      ),
      _SummaryCard(
        label: 'В резерве',
        value: summary.reserved,
        currencySymbol: currencySymbol,
      ),
      _SummaryCard(
        label: 'Выплачено',
        value: summary.paid,
        currencySymbol: currencySymbol,
      ),
    ],
  );
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.label,
    required this.value,
    required this.currencySymbol,
  });

  final String label;
  final String value;
  final String currencySymbol;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 156,
    child: Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 6),
            Text(
              '$value $currencySymbol',
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ],
        ),
      ),
    ),
  );
}

class _EarningsEntryTile extends StatelessWidget {
  const _EarningsEntryTile({required this.entry, required this.currencySymbol});

  final ProviderEarningsEntry entry;
  final String currencySymbol;

  @override
  Widget build(BuildContext context) => Card(
    child: ListTile(
      leading: const Icon(Icons.receipt_long_outlined),
      title: Text(
        entry.orderId.isEmpty ? 'Начисление' : 'Заказ #${entry.orderId}',
      ),
      subtitle: Text(
        [
          entry.statusLabel,
          if (entry.createdAt != null) _formatDate(entry.createdAt!),
          if (entry.grossAmount != '0.00')
            'стоимость ${entry.grossAmount} $currencySymbol',
        ].join(' · '),
      ),
      trailing: Text(
        '${entry.amount} $currencySymbol',
        style: Theme.of(context).textTheme.titleMedium,
      ),
    ),
  );

  String _formatDate(DateTime value) {
    String two(int number) => number.toString().padLeft(2, '0');
    final local = value.toLocal();
    return '${two(local.day)}.${two(local.month)}.${local.year} '
        '${two(local.hour)}:${two(local.minute)}';
  }
}
