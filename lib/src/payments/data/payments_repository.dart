import 'package:sharix_mobile/src/core/network/api_client.dart';
import 'package:sharix_mobile/src/core/utils/json.dart';
import 'package:sharix_mobile/src/orders/data/orders_repository.dart';
import 'package:sharix_mobile/src/payments/models/payment_models.dart';

class PaymentsRepository {
  PaymentsRepository(this._api, this._orders);

  final ApiClient _api;
  final OrdersRepository _orders;

  Future<Uri?> authorize(int orderId) async {
    final response = await _orders.authorizePayment(orderId);
    final raw = response['form_url']?.toString();
    return raw == null || raw.isEmpty ? null : Uri.tryParse(raw);
  }

  Future<PaymentConfig> config() async => PaymentConfig.fromJson(
    jsonMap(
      await _api.request<Object?>(
        'GET',
        _api.apiUrl('/mobile/payments/config/'),
      ),
    ),
  );

  Future<PaymentCardsPayload> cards() async => PaymentCardsPayload.fromJson(
    jsonMap(
      await _api.request<Object?>(
        'GET',
        _api.apiUrl('/mobile/payments/cards/'),
      ),
    ),
  );

  Future<PaymentOperationResult> startCardBinding(String caption) async =>
      PaymentOperationResult.fromJson(
        jsonMap(
          await _api.request<Object?>(
            'POST',
            _api.apiUrl('/mobile/payments/cards/'),
            data: {'caption': caption},
          ),
        ),
      );

  Future<PaymentOperationResult> refreshCards() async =>
      PaymentOperationResult.fromJson(
        jsonMap(
          await _api.request<Object?>(
            'POST',
            _api.apiUrl('/mobile/payments/cards/refresh/'),
          ),
        ),
      );

  Future<PaymentOperationResult> deleteCard(String id) async =>
      PaymentOperationResult.fromJson(
        jsonMap(
          await _api.request<Object?>(
            'DELETE',
            _api.apiUrl('/mobile/payments/cards/$id/'),
          ),
        ),
      );

  Future<PaymentOperationResult> setDefaultCard(String id) async =>
      PaymentOperationResult.fromJson(
        jsonMap(
          await _api.request<Object?>(
            'POST',
            _api.apiUrl('/mobile/payments/cards/$id/default/'),
          ),
        ),
      );

  Future<ProviderEarningsPayload> providerEarnings({
    String? providerId,
  }) async => ProviderEarningsPayload.fromJson(
    jsonMap(
      await _api.request<Object?>(
        'GET',
        _api.apiUrl('/mobile/provider/earnings/'),
        query: {
          if (providerId != null && providerId.isNotEmpty)
            'provider': providerId,
        },
      ),
    ),
  );
}
