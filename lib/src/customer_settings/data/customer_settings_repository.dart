import 'package:sharix_mobile/src/core/network/api_client.dart';
import 'package:sharix_mobile/src/core/utils/json.dart';
import 'package:sharix_mobile/src/customer_settings/models/customer_settings_models.dart';
import 'package:sharix_mobile/src/location/models/address_models.dart';

class CustomerSettingsRepository {
  CustomerSettingsRepository(this._api);

  final ApiClient _api;

  Future<FrequentAddressesPayload> frequentAddresses() async =>
      FrequentAddressesPayload.fromJson(
        jsonMap(
          await _api.request<Object?>(
            'GET',
            _api.apiUrl('/mobile/customer-settings/frequent-addresses/'),
          ),
        ),
      );

  Future<FrequentAddress> frequentAddress(int id) async {
    final response = jsonMap(
      await _api.request<Object?>(
        'GET',
        _api.apiUrl('/mobile/customer-settings/frequent-addresses/$id/'),
      ),
    );
    return FrequentAddress.fromJson(jsonMap(response['item']));
  }

  Future<FrequentAddress> createFrequentAddress({
    required String title,
    required String address,
    required AddressPoint location,
  }) => _saveFrequentAddress(
    method: 'POST',
    title: title,
    address: address,
    location: location,
  );

  Future<FrequentAddress> updateFrequentAddress({
    required int id,
    required String title,
    required String address,
    required AddressPoint location,
  }) => _saveFrequentAddress(
    method: 'PATCH',
    id: id,
    title: title,
    address: address,
    location: location,
  );

  Future<FrequentAddress> _saveFrequentAddress({
    required String method,
    required String title,
    required String address,
    required AddressPoint location,
    int? id,
  }) async {
    final response = jsonMap(
      await _api.request<Object?>(
        method,
        _api.apiUrl(
          id == null
              ? '/mobile/customer-settings/frequent-addresses/'
              : '/mobile/customer-settings/frequent-addresses/$id/',
        ),
        data: {
          'title': title,
          'address': address,
          'location': location.toJson(),
        },
      ),
    );
    return FrequentAddress.fromJson(jsonMap(response['item']));
  }

  Future<void> deleteFrequentAddress(int id) async {
    await _api.request<Object?>(
      'DELETE',
      _api.apiUrl('/mobile/customer-settings/frequent-addresses/$id/'),
    );
  }

  Future<PreferredProvidersPayload> preferredProviders({
    int? serviceId,
  }) async => PreferredProvidersPayload.fromJson(
    jsonMap(
      await _api.request<Object?>(
        'GET',
        _api.apiUrl('/mobile/customer-settings/preferred-providers/'),
        query: {if (serviceId != null) 'service_id': serviceId},
      ),
    ),
  );

  Future<PreferredProviderPreference> addPreferredProvider({
    required int serviceId,
    required int providerId,
  }) async {
    final response = jsonMap(
      await _api.request<Object?>(
        'POST',
        _api.apiUrl('/mobile/customer-settings/preferred-providers/'),
        data: {'service_id': serviceId, 'provider_id': providerId},
      ),
    );
    return PreferredProviderPreference.fromJson(jsonMap(response['item']));
  }

  Future<void> deletePreferredProvider(int id) async {
    await _api.request<Object?>(
      'DELETE',
      _api.apiUrl('/mobile/customer-settings/preferred-providers/$id/'),
    );
  }

  Future<PreferredProvidersPayload> reorderPreferredProviders({
    required int serviceId,
    required List<int> preferenceIds,
  }) async => PreferredProvidersPayload.fromJson(
    jsonMap(
      await _api.request<Object?>(
        'PUT',
        _api.apiUrl('/mobile/customer-settings/preferred-providers/reorder/'),
        data: {'service_id': serviceId, 'preference_ids': preferenceIds},
      ),
    ),
  );
}
