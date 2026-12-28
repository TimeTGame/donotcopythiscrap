import 'package:flutter_test/flutter_test.dart';
import 'package:sharix_mobile/src/orders/models/additional_spending_models.dart';

void main() {
  test(
    'additional spending snapshot preserves server actions and unlimited limit',
    () {
      final snapshot = AdditionalSpendingSnapshot.fromJson({
        'order_id': 42,
        'ticket_id': 7,
        'currency': 'RUB',
        'confirmed_amount': '300.00',
        'included_amount': '50.00',
        'remaining_amount': null,
        'available_actions': ['additional_purchase.create'],
        'policy': {
          'revision': 2,
          'allow_provider_purchases': true,
          'allow_provider_related_services': false,
          'limit_amount': null,
          'limit_unlimited': true,
          'currency': 'RUB',
        },
        'purchases': [
          {
            'public_id': 'purchase-1',
            'title': 'Materials',
            'amount': '300.00',
            'currency': 'RUB',
            'state': 'DRAFT',
            'proofs': [
              {
                'artifact_public_id': 'artifact-1',
                'title': 'Receipt',
                'filename': 'receipt.pdf',
                'media_type': 'application/pdf',
                'download_url': '/proof/artifact-1/',
              },
            ],
            'available_actions': [
              'additional_purchase.attach_proof',
              'additional_purchase.confirm',
            ],
          },
        ],
      });

      expect(snapshot.orderId, 42);
      expect(snapshot.policy.limitUnlimited, isTrue);
      expect(snapshot.totals.remainingAmount, isNull);
      expect(snapshot.can(AdditionalSpendingAction.createPurchase), isTrue);
      expect(snapshot.purchases.single.isDraft, isTrue);
      expect(
        snapshot.purchases.single.can(AdditionalSpendingAction.confirmPurchase),
        isTrue,
      );
      expect(snapshot.purchases.single.proofs.single.filename, 'receipt.pdf');
    },
  );

  test('payment breakdown is only a parser, not a calculator', () {
    final breakdown = PaymentBreakdown.fromJson({
      'service_gross_amount': '10000.00',
      'compensation_amount': '6000.00',
      'compensation_processing_fee_amount': '180.00',
      'customer_charge_gross_amount': '16180.00',
      'provider_service_reward_amount': '8500.00',
      'currency': 'RUB',
    });

    expect(breakdown.serviceAmount, '10000.00');
    expect(breakdown.additionalExpensesAmount, '6000.00');
    expect(breakdown.additionalExpensesProcessingFeeAmount, '180.00');
    expect(breakdown.totalAmount, '16180.00');
    expect(breakdown.providerServiceRewardAmount, '8500.00');
    expect(breakdown.providerExpenseReimbursementAmount, '6000.00');
  });
}
