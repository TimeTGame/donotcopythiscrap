import 'package:sharix_mobile/src/core/utils/json.dart';

abstract final class AdditionalSpendingAction {
  static const updatePolicy = 'additional_spending.update_policy';
  static const createPurchase = 'additional_purchase.create';
  static const attachProof = 'additional_purchase.attach_proof';
  static const confirmPurchase = 'additional_purchase.confirm';
  static const cancelPurchase = 'additional_purchase.cancel';
}

class AdditionalSpendingPolicyDraft {
  const AdditionalSpendingPolicyDraft({
    required this.allowProviderPurchases,
    required this.allowProviderRelatedServices,
    required this.unlimited,
    required this.limitAmount,
    this.currency = 'RUB',
  });

  final bool allowProviderPurchases;
  final bool allowProviderRelatedServices;
  final bool unlimited;
  final String? limitAmount;
  final String currency;

  bool get enabled => allowProviderPurchases || allowProviderRelatedServices;

  Map<String, dynamic> toJson() => {
    'allow_provider_purchases': allowProviderPurchases,
    'allow_provider_related_services': allowProviderRelatedServices,
    'unlimited': enabled && unlimited,
    if (enabled && !unlimited) 'limit_amount': limitAmount ?? '0.00',
    'currency': currency,
  };
}

class AdditionalSpendingPolicySnapshot {
  const AdditionalSpendingPolicySnapshot({
    required this.publicId,
    required this.revision,
    required this.allowProviderPurchases,
    required this.allowProviderRelatedServices,
    required this.limitAmount,
    required this.limitUnlimited,
    required this.currency,
    required this.source,
    required this.effectiveAt,
    required this.changedAt,
  });

  factory AdditionalSpendingPolicySnapshot.fromJson(
    Map<String, dynamic> json,
  ) => AdditionalSpendingPolicySnapshot(
    publicId: jsonString(json['public_id']),
    revision: jsonInt(json['revision']),
    allowProviderPurchases: jsonBool(json['allow_provider_purchases']),
    allowProviderRelatedServices: jsonBool(
      json['allow_provider_related_services'],
    ),
    limitAmount: json['limit_amount']?.toString(),
    limitUnlimited: jsonBool(json['limit_unlimited']),
    currency: jsonString(json['currency'], 'RUB'),
    source: jsonString(json['source']),
    effectiveAt: jsonDate(json['effective_at']),
    changedAt: jsonDate(json['changed_at']),
  );

  final String publicId;
  final int revision;
  final bool allowProviderPurchases;
  final bool allowProviderRelatedServices;
  final String? limitAmount;
  final bool limitUnlimited;
  final String currency;
  final String source;
  final DateTime? effectiveAt;
  final DateTime? changedAt;
}

class AdditionalPurchaseProof {
  const AdditionalPurchaseProof({
    required this.artifactPublicId,
    required this.title,
    required this.mediaType,
    required this.filename,
    required this.downloadUrl,
  });

  factory AdditionalPurchaseProof.fromJson(Map<String, dynamic> json) =>
      AdditionalPurchaseProof(
        artifactPublicId: jsonString(json['artifact_public_id']),
        title: jsonString(json['title']),
        mediaType: jsonString(json['media_type']),
        filename: jsonString(json['filename']),
        downloadUrl: jsonString(
          json['api_download_url'] ?? json['download_url'],
        ),
      );

  final String artifactPublicId;
  final String title;
  final String mediaType;
  final String filename;
  final String downloadUrl;
}

class AdditionalPurchase {
  const AdditionalPurchase({
    required this.publicId,
    required this.stagePublicId,
    required this.stageTitle,
    required this.title,
    required this.description,
    required this.amount,
    required this.currency,
    required this.purchasedAt,
    required this.providerName,
    required this.state,
    required this.compensationStatus,
    required this.proofs,
    required this.availableActions,
    required this.createdAt,
  });

  factory AdditionalPurchase.fromJson(Map<String, dynamic> json) =>
      AdditionalPurchase(
        publicId: jsonString(json['public_id']),
        stagePublicId:
            jsonString(json['stage_public_id']).isEmpty
                ? null
                : jsonString(json['stage_public_id']),
        stageTitle: jsonString(json['stage_title']),
        title: jsonString(json['title']),
        description: jsonString(json['description']),
        amount: jsonString(json['amount'], '0.00'),
        currency: jsonString(json['currency'], 'RUB'),
        purchasedAt: jsonDate(json['purchased_at']),
        providerName: jsonString(json['provider_name']),
        state: jsonString(json['state']).toUpperCase(),
        compensationStatus: jsonString(json['compensation_status']),
        proofs: [
          for (final item in jsonList(json['proofs']))
            AdditionalPurchaseProof.fromJson(jsonMap(item)),
        ],
        availableActions: [
          for (final item in jsonList(json['available_actions']))
            jsonString(item).toLowerCase(),
        ],
        createdAt: jsonDate(json['created_at']),
      );

  final String publicId;
  final String? stagePublicId;
  final String stageTitle;
  final String title;
  final String description;
  final String amount;
  final String currency;
  final DateTime? purchasedAt;
  final String providerName;
  final String state;
  final String compensationStatus;
  final List<AdditionalPurchaseProof> proofs;
  final List<String> availableActions;
  final DateTime? createdAt;

  bool can(String action) => availableActions.contains(action.toLowerCase());
  bool get isDraft => state == 'DRAFT';
  bool get isConfirmed => state == 'CONFIRMED';
}

class AdditionalSpendingTotals {
  const AdditionalSpendingTotals({
    required this.confirmedAmount,
    required this.includedAmount,
    required this.remainingAmount,
    required this.currency,
  });

  final String confirmedAmount;
  final String includedAmount;
  final String? remainingAmount;
  final String currency;
}

class PaymentBreakdown {
  const PaymentBreakdown({
    required this.serviceAmount,
    required this.additionalExpensesAmount,
    required this.additionalExpensesProcessingFeeAmount,
    required this.totalAmount,
    required this.providerServiceRewardAmount,
    required this.providerExpenseReimbursementAmount,
    required this.currency,
  });

  factory PaymentBreakdown.fromJson(Map<String, dynamic> json) =>
      PaymentBreakdown(
        serviceAmount: jsonString(
          json['service_amount'] ?? json['service_gross_amount'],
        ),
        additionalExpensesAmount: jsonString(
          json['additional_expenses_amount'] ?? json['compensation_amount'],
        ),
        additionalExpensesProcessingFeeAmount: jsonString(
          json['additional_expenses_processing_fee_amount'] ??
              json['compensation_processing_fee_amount'],
        ),
        totalAmount: jsonString(
          json['total_amount'] ?? json['customer_charge_gross_amount'],
        ),
        providerServiceRewardAmount: jsonString(
          json['provider_service_reward_amount'],
        ),
        providerExpenseReimbursementAmount: jsonString(
          json['provider_expense_reimbursement_amount'] ??
              json['compensation_amount'],
        ),
        currency: jsonString(json['currency'], 'RUB'),
      );

  final String serviceAmount;
  final String additionalExpensesAmount;
  final String additionalExpensesProcessingFeeAmount;
  final String totalAmount;
  final String providerServiceRewardAmount;
  final String providerExpenseReimbursementAmount;
  final String currency;

  bool get hasCustomerBreakdown =>
      serviceAmount.isNotEmpty ||
      additionalExpensesAmount.isNotEmpty ||
      additionalExpensesProcessingFeeAmount.isNotEmpty ||
      totalAmount.isNotEmpty;

  bool get hasProviderBreakdown =>
      providerServiceRewardAmount.isNotEmpty ||
      providerExpenseReimbursementAmount.isNotEmpty;
}

class AdditionalSpendingSnapshot {
  const AdditionalSpendingSnapshot({
    required this.orderId,
    required this.ticketId,
    required this.policy,
    required this.totals,
    required this.availableActions,
    required this.purchases,
    required this.paymentBreakdown,
  });

  factory AdditionalSpendingSnapshot.fromJson(Map<String, dynamic> json) {
    final policy = AdditionalSpendingPolicySnapshot.fromJson(
      jsonMap(json['policy']),
    );
    final breakdownJson = jsonMap(json['payment_breakdown']);
    return AdditionalSpendingSnapshot(
      orderId: jsonInt(json['order_id']),
      ticketId: jsonInt(json['ticket_id']),
      policy: policy,
      totals: AdditionalSpendingTotals(
        confirmedAmount: jsonString(json['confirmed_amount'], '0.00'),
        includedAmount: jsonString(json['included_amount'], '0.00'),
        remainingAmount:
            json['remaining_amount'] == null
                ? null
                : jsonString(json['remaining_amount'], '0.00'),
        currency: jsonString(json['currency'], policy.currency),
      ),
      availableActions: [
        for (final item in jsonList(json['available_actions']))
          jsonString(item).toLowerCase(),
      ],
      purchases: [
        for (final item in jsonList(json['purchases']))
          AdditionalPurchase.fromJson(jsonMap(item)),
      ],
      paymentBreakdown:
          breakdownJson.isEmpty
              ? null
              : PaymentBreakdown.fromJson(breakdownJson),
    );
  }

  final int orderId;
  final int ticketId;
  final AdditionalSpendingPolicySnapshot policy;
  final AdditionalSpendingTotals totals;
  final List<String> availableActions;
  final List<AdditionalPurchase> purchases;
  final PaymentBreakdown? paymentBreakdown;

  bool can(String action) => availableActions.contains(action.toLowerCase());
}

class AdditionalPurchaseDraft {
  const AdditionalPurchaseDraft({
    required this.title,
    required this.amount,
    this.description = '',
    this.stagePublicId,
    this.currency = 'RUB',
  });

  final String title;
  final String description;
  final String amount;
  final String? stagePublicId;
  final String currency;

  Map<String, dynamic> toJson() => {
    'title': title,
    'description': description,
    'amount': amount,
    'currency': currency,
    if (stagePublicId != null && stagePublicId!.isNotEmpty)
      'stage_public_id': stagePublicId,
  };
}

class AdditionalPurchaseProofDraft {
  const AdditionalPurchaseProofDraft({
    required this.bytes,
    required this.filename,
  });

  final List<int> bytes;
  final String filename;
}
