import 'package:sharix_mobile/src/core/utils/json.dart';

class PaymentConfig {
  const PaymentConfig({
    required this.enabled,
    required this.mode,
    required this.modeLabel,
    required this.message,
    required this.currencySymbol,
    required this.personalAvailable,
    required this.personalRole,
    required this.personalProfileExists,
    required this.personalReason,
    required this.personalCanActivateLocally,
    required this.personalAccountUrl,
    required this.cardsEnabled,
    required this.personalWebUrl,
    required this.corporateAvailable,
    required this.corporateClients,
    required this.corporateWebUrl,
    required this.corporateMessage,
    required this.providerEarningsEnabled,
    required this.providerWebUrl,
  });

  factory PaymentConfig.fromJson(Map<String, dynamic> json) {
    final currency = jsonMap(json['currency']);
    final personal = jsonMap(json['personal']);
    final corporate = jsonMap(json['corporate']);
    final provider = jsonMap(json['provider']);
    return PaymentConfig(
      enabled: jsonBool(json['enabled']),
      mode: jsonString(json['mode']),
      modeLabel: jsonString(json['mode_label']),
      message: jsonString(json['message']),
      currencySymbol: jsonString(currency['symbol'], '₽'),
      personalAvailable: jsonBool(
        personal['order_available'] ?? personal['available'],
      ),
      personalRole: jsonBool(personal['role']),
      personalProfileExists: jsonBool(personal['profile_exists']),
      personalReason: jsonString(personal['reason']),
      personalCanActivateLocally: jsonBool(personal['can_activate_locally']),
      personalAccountUrl: jsonString(personal['account_url']),
      cardsEnabled: jsonBool(personal['cards_enabled']),
      personalWebUrl: jsonString(personal['web_url']),
      corporateAvailable: jsonBool(corporate['available']),
      corporateClients: jsonList(corporate['clients'])
          .map((item) => PaymentCorporateClient.fromJson(jsonMap(item)))
          .toList(growable: false),
      corporateWebUrl: jsonString(corporate['web_url']),
      corporateMessage: jsonString(corporate['message']),
      providerEarningsEnabled: jsonBool(provider['earnings_enabled']),
      providerWebUrl: jsonString(provider['web_url']),
    );
  }

  final bool enabled;
  final String mode;
  final String modeLabel;
  final String message;
  final String currencySymbol;
  final bool personalAvailable;
  final bool personalRole;
  final bool personalProfileExists;
  final String personalReason;
  final bool personalCanActivateLocally;
  final String personalAccountUrl;
  final bool cardsEnabled;
  final String personalWebUrl;
  final bool corporateAvailable;
  final List<PaymentCorporateClient> corporateClients;
  final String corporateWebUrl;
  final String corporateMessage;
  final bool providerEarningsEnabled;
  final String providerWebUrl;
}

class PaymentCorporateClient {
  const PaymentCorporateClient({required this.id, required this.title});

  factory PaymentCorporateClient.fromJson(Map<String, dynamic> json) =>
      PaymentCorporateClient(
        id: jsonInt(json['id']),
        title: jsonString(json['title']),
      );

  final int id;
  final String title;
}

class PaymentCard {
  const PaymentCard({
    required this.id,
    required this.label,
    required this.caption,
    required this.expiryDate,
    required this.isDefault,
    required this.active,
    required this.ready,
  });

  factory PaymentCard.fromJson(Map<String, dynamic> json) => PaymentCard(
    id: jsonString(json['id']),
    label: jsonString(json['label'], 'Карта'),
    caption: jsonString(json['caption']),
    expiryDate: jsonString(json['expiry_date']),
    isDefault: jsonBool(json['is_default']),
    active: jsonBool(json['active']),
    ready: jsonBool(json['ready']),
  );

  final String id;
  final String label;
  final String caption;
  final String expiryDate;
  final bool isDefault;
  final bool active;
  final bool ready;
}

class PaymentCardsPayload {
  const PaymentCardsPayload({
    required this.enabled,
    required this.mode,
    required this.message,
    required this.cards,
  });

  factory PaymentCardsPayload.fromJson(Map<String, dynamic> json) =>
      PaymentCardsPayload(
        enabled: jsonBool(json['enabled']),
        mode: jsonString(json['mode']),
        message: jsonString(json['message']),
        cards: jsonList(json['cards'])
            .map((item) => PaymentCard.fromJson(jsonMap(item)))
            .toList(growable: false),
      );

  final bool enabled;
  final String mode;
  final String message;
  final List<PaymentCard> cards;
}

class PaymentOperationResult {
  const PaymentOperationResult({
    required this.success,
    required this.message,
    required this.formUrl,
  });

  factory PaymentOperationResult.fromJson(Map<String, dynamic> json) =>
      PaymentOperationResult(
        success: jsonBool(json['success']),
        message: jsonString(json['message']),
        formUrl: jsonString(json['form_url']),
      );

  final bool success;
  final String message;
  final String formUrl;
}

class ProviderEarningsPosition {
  const ProviderEarningsPosition({required this.id, required this.title});

  factory ProviderEarningsPosition.fromJson(Map<String, dynamic> json) =>
      ProviderEarningsPosition(
        id: jsonString(json['id']),
        title: jsonString(json['title'], 'Исполнительская позиция'),
      );

  final String id;
  final String title;
}

class ProviderEarningsSummary {
  const ProviderEarningsSummary({
    required this.earned,
    required this.pending,
    required this.available,
    required this.reserved,
    required this.paid,
  });

  factory ProviderEarningsSummary.fromJson(Map<String, dynamic> json) =>
      ProviderEarningsSummary(
        earned: jsonString(json['earned'], '0.00'),
        pending: jsonString(json['pending'], '0.00'),
        available: jsonString(json['available'], '0.00'),
        reserved: jsonString(json['reserved'], '0.00'),
        paid: jsonString(json['paid'], '0.00'),
      );

  final String earned;
  final String pending;
  final String available;
  final String reserved;
  final String paid;
}

class ProviderEarningsEntry {
  const ProviderEarningsEntry({
    required this.id,
    required this.orderId,
    required this.createdAt,
    required this.amount,
    required this.grossAmount,
    required this.status,
  });

  factory ProviderEarningsEntry.fromJson(Map<String, dynamic> json) =>
      ProviderEarningsEntry(
        id: jsonString(json['id']),
        orderId: jsonString(json['order_id']),
        createdAt: jsonDate(json['created_at']),
        amount: jsonString(json['amount'], '0.00'),
        grossAmount: jsonString(json['gross_amount'], '0.00'),
        status: jsonString(json['status']),
      );

  final String id;
  final String orderId;
  final DateTime? createdAt;
  final String amount;
  final String grossAmount;
  final String status;

  String get statusLabel => switch (status) {
    'paid' => 'Выплачено',
    'reserved' => 'В резерве',
    'pending' => 'Ожидается',
    _ => 'Доступно',
  };
}

class ProviderEarningsPayload {
  const ProviderEarningsPayload({
    required this.enabled,
    required this.mode,
    required this.message,
    required this.currencySymbol,
    required this.positions,
    required this.selectedPositionId,
    required this.summary,
    required this.entries,
  });

  factory ProviderEarningsPayload.fromJson(Map<String, dynamic> json) =>
      ProviderEarningsPayload(
        enabled: jsonBool(json['enabled']),
        mode: jsonString(json['mode']),
        message: jsonString(json['message']),
        currencySymbol: jsonString(jsonMap(json['currency'])['symbol'], '₽'),
        positions: jsonList(json['positions'])
            .map((item) => ProviderEarningsPosition.fromJson(jsonMap(item)))
            .toList(growable: false),
        selectedPositionId: jsonString(json['selected_position_id']),
        summary: ProviderEarningsSummary.fromJson(jsonMap(json['summary'])),
        entries: jsonList(json['entries'])
            .map((item) => ProviderEarningsEntry.fromJson(jsonMap(item)))
            .toList(growable: false),
      );

  final bool enabled;
  final String mode;
  final String message;
  final String currencySymbol;
  final List<ProviderEarningsPosition> positions;
  final String selectedPositionId;
  final ProviderEarningsSummary summary;
  final List<ProviderEarningsEntry> entries;
}
