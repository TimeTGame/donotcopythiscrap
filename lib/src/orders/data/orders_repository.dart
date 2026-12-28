import 'package:dio/dio.dart';
import 'package:sharix_mobile/src/core/models/api_page.dart';
import 'package:sharix_mobile/src/core/network/api_client.dart';
import 'package:sharix_mobile/src/core/utils/json.dart';
import 'package:sharix_mobile/src/orders/models/additional_spending_models.dart';
import 'package:sharix_mobile/src/orders/models/order_models.dart';
import 'package:sharix_mobile/src/orders/models/order_execution_models.dart';

class OrderActionExecutionResult {
  const OrderActionExecutionResult({
    required this.success,
    required this.message,
    required this.actionCode,
    required this.details,
    required this.order,
  });

  final bool success;
  final String message;
  final String actionCode;
  final Map<String, dynamic> details;
  final OrderModel order;
}

class OrdersRepository {
  OrdersRepository(this._api);
  final ApiClient _api;

  Future<OrderCreationOptions> creationOptions({
    int? corpClientId,
    int? categoryId,
    int? serviceId,
    int? providerId,
    int? resourceId,
  }) async {
    final response = jsonMap(
      await _api.request<Object?>(
        'GET',
        _api.apiUrl('/mobile/orders/options/'),
        query: {
          if (corpClientId != null) 'corp_client_id': corpClientId,
          if (categoryId != null) 'service_category_id': categoryId,
          if (serviceId != null) 'service_id': serviceId,
          if (providerId != null) 'provider_id': providerId,
          if (resourceId != null) 'resource_id': resourceId,
        },
      ),
    );
    return OrderCreationOptions.fromJson(response);
  }

  Future<ApiPage<OrderModel>> list(String scope, {String? cursor}) async {
    final response = await _api.request<Object?>(
      'GET',
      _api.apiUrl('/orders/'),
      query: {'scope': scope, if (cursor != null) 'cursor': cursor},
    );
    return ApiPage<OrderModel>.fromResponse(response, OrderModel.fromJson);
  }

  Future<OrderModel> detail(int id) async {
    final response = await _api.request<Object?>(
      'GET',
      _api.apiUrl('/orders/$id/'),
    );
    return OrderModel.fromJson(_unwrapOrder(response));
  }

  Future<List<OrderEvent>> events(int id) async {
    final response = jsonMap(
      await _api.request<Object?>('GET', _api.apiUrl('/orders/$id/events/')),
    );
    return [
      for (final item in jsonList(response['events']))
        OrderEvent.fromJson(jsonMap(item)),
    ];
  }

  Future<OrderExecutionSnapshot> execution(int id) async {
    final response = jsonMap(
      await _api.request<Object?>('GET', _api.apiUrl('/orders/$id/execution/')),
    );
    return OrderExecutionSnapshot.fromJson(response);
  }

  Future<OrderExecutionSnapshot> performExecutionAction(
    int id,
    String actionCode, {
    Map<String, dynamic> payload = const {},
  }) async {
    final response = jsonMap(
      await _api.request<Object?>(
        'POST',
        _api.apiUrl('/orders/$id/execution/'),
        data: {'action_code': actionCode, 'payload': payload},
      ),
    );
    final execution = jsonMap(response['execution']);
    if (execution.isNotEmpty) {
      return OrderExecutionSnapshot.fromJson(execution);
    }
    return this.execution(id);
  }

  Future<OrderModel> create(CreateOrderDraft draft) async {
    final response = await _api.request<Object?>(
      'POST',
      _api.apiUrl('/orders/'),
      data: draft.toJson(),
    );
    return OrderModel.fromJson(_unwrapOrder(response));
  }

  Future<OrderActionExecutionResult> performActionResult(
    int id,
    String action, {
    GeoPoint? location,
  }) async {
    final response = jsonMap(
      await _api.request<Object?>(
        'POST',
        _api.apiUrl('/orders/$id/actions/'),
        data: {
          'action': action,
          if (location != null) 'location': location.toJson(),
        },
      ),
    );
    return OrderActionExecutionResult(
      success: jsonBool(response['success'], true),
      message: jsonString(response['message']),
      actionCode: jsonString(response['action_code'] ?? action),
      details: jsonMap(response['details']),
      order: OrderModel.fromJson(_unwrapOrder(response)),
    );
  }

  Future<OrderModel> performAction(
    int id,
    String action, {
    GeoPoint? location,
  }) async => (await performActionResult(id, action, location: location)).order;

  Future<String> submitHandlerIntent(
    int id,
    String action, {
    GeoPoint? location,
  }) async {
    final response = jsonMap(
      await _api.request<Object?>(
        'POST',
        _api.apiUrl('/orders/$id/handler-intents/'),
        data: {
          'action': action,
          if (location != null)
            'action_payload': {
              'latitude': location.latitude,
              'longitude': location.longitude,
            },
        },
      ),
    );
    return jsonString(response['message']);
  }

  Future<Map<String, dynamic>> uploadProviderTrack(
    int id,
    String gpx, {
    required String endpointTemplate,
    bool finalized = false,
  }) async {
    final endpoint = endpointTemplate.replaceAll('{order_id}', '$id');
    final url =
        endpoint.startsWith('http://') || endpoint.startsWith('https://')
            ? endpoint
            : '${_api.baseUrl.replaceAll(RegExp(r'/+$'), '')}/'
                '${endpoint.replaceAll(RegExp(r'^/+'), '')}';
    return jsonMap(
      await _api.request<Object?>(
        'PUT',
        url,
        data: gpx,
        headers: {
          'Content-Type': 'application/gpx+xml; charset=utf-8',
          'X-Track-Filename': 'provider-track.gpx',
          'X-Track-Final': finalized ? 'true' : 'false',
        },
      ),
    );
  }

  Future<AdditionalSpendingSnapshot> additionalSpending(int id) async {
    final response = jsonMap(
      await _api.request<Object?>(
        'GET',
        _api.apiUrl('/orders/$id/additional-spending/'),
      ),
    );
    return AdditionalSpendingSnapshot.fromJson(response);
  }

  Future<AdditionalSpendingSnapshot> updateAdditionalSpendingPolicy(
    int id,
    AdditionalSpendingPolicyDraft draft,
  ) async {
    final response = jsonMap(
      await _api.request<Object?>(
        'POST',
        _api.apiUrl('/orders/$id/additional-spending/policy/'),
        data: draft.toJson(),
      ),
    );
    return AdditionalSpendingSnapshot.fromJson(response);
  }

  Future<AdditionalSpendingSnapshot> createAdditionalPurchase(
    int id,
    AdditionalPurchaseDraft draft,
  ) async {
    final response = jsonMap(
      await _api.request<Object?>(
        'POST',
        _api.apiUrl('/orders/$id/additional-purchases/'),
        data: draft.toJson(),
      ),
    );
    return AdditionalSpendingSnapshot.fromJson(response);
  }

  Future<AdditionalSpendingSnapshot> attachAdditionalPurchaseProof(
    int id,
    String purchasePublicId,
    AdditionalPurchaseProofDraft proof,
  ) async {
    final response = jsonMap(
      await _api.request<Object?>(
        'POST',
        _api.apiUrl(
          '/orders/$id/additional-purchases/$purchasePublicId/proof/',
        ),
        data: FormData.fromMap({
          'proof': MultipartFile.fromBytes(
            proof.bytes,
            filename: proof.filename,
          ),
        }),
      ),
    );
    return AdditionalSpendingSnapshot.fromJson(response);
  }

  Future<AdditionalSpendingSnapshot> performAdditionalPurchaseAction(
    int id,
    String purchasePublicId,
    String action,
  ) async {
    final response = jsonMap(
      await _api.request<Object?>(
        'POST',
        _api.apiUrl(
          '/orders/$id/additional-purchases/$purchasePublicId/$action/',
        ),
        data: const {},
      ),
    );
    return AdditionalSpendingSnapshot.fromJson(response);
  }

  Future<List<int>> downloadAdditionalPurchaseProof(String downloadUrl) async {
    final url =
        downloadUrl.startsWith('http://') || downloadUrl.startsWith('https://')
            ? downloadUrl
            : '${_api.baseUrl.replaceAll(RegExp(r'/+$'), '')}/'
                '${downloadUrl.replaceAll(RegExp(r'^/+'), '')}';
    return _api.requestBytes('GET', url);
  }

  Future<Map<String, dynamic>> paymentState(int id) async {
    final response = jsonMap(
      await _api.request<Object?>(
        'GET',
        _api.apiUrl('/orders/$id/payment-state/'),
      ),
    );
    return jsonMap(response['payment_state']).isNotEmpty
        ? jsonMap(response['payment_state'])
        : response;
  }

  Future<Map<String, dynamic>> authorizePayment(int id) async => jsonMap(
    await _api.request<Object?>(
      'POST',
      _api.apiUrl('/orders/$id/payment/authorize/'),
      data: const {},
    ),
  );

  Future<Map<String, dynamic>> syncPayment(int id) async => jsonMap(
    await _api.request<Object?>(
      'POST',
      _api.apiUrl('/orders/$id/payment/status-sync/'),
    ),
  );

  Future<Map<String, dynamic>> ratingState(int id) async {
    final response = jsonMap(
      await _api.request<Object?>(
        'GET',
        _api.apiUrl('/orders/$id/rating-state/'),
      ),
    );
    return jsonMap(response['rating_state']).isNotEmpty
        ? jsonMap(response['rating_state'])
        : response;
  }

  Future<void> submitRating(int id, String value, String comment) async {
    await _api.request<Object?>(
      'POST',
      _api.apiUrl('/orders/$id/rating/'),
      data: {'rating_type': value, 'comment': comment},
    );
  }

  Map<String, dynamic> _unwrapOrder(Object? response) {
    final map = jsonMap(response);
    final order = jsonMap(map['order']);
    return order.isNotEmpty ? order : map;
  }
}
