import 'package:sharix_mobile/src/core/network/api_client.dart';
import 'package:sharix_mobile/src/core/utils/json.dart';
import 'package:sharix_mobile/src/orders/models/order_models.dart';
import 'package:sharix_mobile/src/provider/data/provider_models.dart';

class ProviderRepository {
  ProviderRepository(this._api);
  final ApiClient _api;

  Future<ProviderOffersPayload> offers() async {
    final response = jsonMap(
      await _api.request<Object?>(
        'GET',
        _api.apiUrl('/mobile/provider/offers/'),
      ),
    );
    return ProviderOffersPayload.fromJson(response);
  }

  Future<ProviderOfferOptions> offerOptions({
    int? companyId,
    int? categoryId,
    int? serviceId,
    int? resourceId,
  }) async {
    final response = jsonMap(
      await _api.request<Object?>(
        'GET',
        _api.apiUrl('/mobile/provider/offers/options/'),
        query: {
          if (companyId != null) 'company_id': companyId,
          if (categoryId != null) 'service_category_id': categoryId,
          if (serviceId != null) 'service_id': serviceId,
          if (resourceId != null) 'resource_id': resourceId,
        },
      ),
    );
    return ProviderOfferOptions.fromJson(response);
  }

  Future<ProviderOffer> createOffer(Map<String, dynamic> payload) async {
    final response = jsonMap(
      await _api.request<Object?>(
        'POST',
        _api.apiUrl('/mobile/provider/offers/'),
        data: payload,
      ),
    );
    return ProviderOffer.fromJson(jsonMap(response['offer']));
  }

  Future<ProviderAvailabilitySummary> availability() async {
    final response = jsonMap(
      await _api.request<Object?>(
        'GET',
        _api.apiUrl('/mobile/provider/availability/'),
      ),
    );
    return ProviderAvailabilitySummary.fromJson(jsonMap(response['summary']));
  }

  Future<ProviderAvailabilitySummary> updateAll({
    bool? available,
    int? gap,
  }) async {
    final response = jsonMap(
      await _api.request<Object?>(
        'PATCH',
        _api.apiUrl('/mobile/provider/availability/'),
        data: {
          if (available != null) 'available': available,
          if (gap != null) 'gap': gap,
        },
      ),
    );
    return ProviderAvailabilitySummary.fromJson(jsonMap(response['summary']));
  }

  Future<ProviderOffer> updateOffer(
    int id, {
    bool? available,
    int? gap,
    GeoPoint? location,
  }) async {
    final response = jsonMap(
      await _api.request<Object?>(
        'PATCH',
        _api.apiUrl('/mobile/provider/offers/$id/availability/'),
        data: {
          if (available != null) 'available': available,
          if (gap != null) 'gap': gap,
          if (location != null) 'location': location.toJson(),
        },
      ),
    );
    return ProviderOffer.fromJson(jsonMap(response['offer']));
  }
}
