import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sharix_mobile/generated/l10n/app_localizations.dart';
import 'package:sharix_mobile/src/orders/presentation/order_providers.dart';

/// The server supplies actions and visible history; no local lifecycle policy.
class AdditionalSpendingEntry extends ConsumerWidget {
  const AdditionalSpendingEntry({super.key, required this.orderId});

  final int orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final snapshot =
        ref.watch(additionalSpendingProvider(orderId)).asData?.value;
    if (snapshot == null ||
        (snapshot.availableActions.isEmpty && snapshot.purchases.isEmpty)) {
      return const SizedBox.shrink();
    }
    return OutlinedButton.icon(
      key: const ValueKey('order-additional-spending'),
      onPressed: () => context.push('/orders/$orderId/additional-spending'),
      icon: const Icon(Icons.receipt_long_outlined),
      label: Text(AppLocalizations.of(context).additionalSpendingTitle),
    );
  }
}
