import 'package:sharix_mobile/src/core/network/api_client.dart';
import 'package:sharix_mobile/src/core/utils/json.dart';
import 'package:sharix_mobile/src/location/models/address_models.dart';

class GeocodingRepository {
  GeocodingRepository(this._api);

  final ApiClient _api;

  Future<List<AddressSelection>> search(String query, {int limit = 5}) async {
    final response = await _api.request<Object?>(
      'GET',
      _api.apiUrl('/mobile/locations/search/'),
      query: {'q': query.trim(), 'limit': limit},
    );
    final payload = jsonMap(response);
    return [
      for (final item in jsonList(payload['results']))
        AddressSelection.fromJson(jsonMap(item)),
    ];
  }

  Future<AddressSelection> reverse(AddressPoint point) async {
    final response = await _api.request<Object?>(
      'GET',
      _api.apiUrl('/mobile/locations/reverse/'),
      query: {'latitude': point.latitude, 'longitude': point.longitude},
    );
    final payload = jsonMap(response);
    return AddressSelection.fromJson(jsonMap(payload['result']));
  }
}
