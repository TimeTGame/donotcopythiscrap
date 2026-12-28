import 'package:sharix_mobile/src/core/network/api_client.dart';
import 'package:sharix_mobile/src/core/utils/json.dart';
import 'package:sharix_mobile/src/maps/data/map_models.dart';

class MapRepository {
  MapRepository(this._api);
  final ApiClient _api;

  Future<MobileMapPayload> objects() async {
    final response = jsonMap(
      await _api.request<Object?>('GET', _api.apiUrl('/mobile/map/objects/')),
    );
    return MobileMapPayload.fromJson(response);
  }
}
