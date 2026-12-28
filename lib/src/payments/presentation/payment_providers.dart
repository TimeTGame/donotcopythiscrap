import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sharix_mobile/src/core/providers/core_providers.dart';
import 'package:sharix_mobile/src/payments/models/payment_models.dart';

final paymentConfigProvider = FutureProvider.autoDispose<PaymentConfig>(
  (ref) => ref.watch(paymentsRepositoryProvider).config(),
);

final paymentCardsProvider = FutureProvider.autoDispose<PaymentCardsPayload>(
  (ref) => ref.watch(paymentsRepositoryProvider).cards(),
);

final providerEarningsProvider = FutureProvider.autoDispose
    .family<ProviderEarningsPayload, String?>(
      (ref, providerId) => ref
          .watch(paymentsRepositoryProvider)
          .providerEarnings(providerId: providerId),
    );

void invalidatePaymentCards(WidgetRef ref) {
  ref.invalidate(paymentCardsProvider);
}
