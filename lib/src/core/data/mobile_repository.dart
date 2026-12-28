import 'package:sharix_mobile/src/core/models/mobile_models.dart';
import 'package:sharix_mobile/src/core/network/api_client.dart';
import 'package:sharix_mobile/src/core/utils/json.dart';

class MobileRepository {
  MobileRepository(this._api);
  final ApiClient _api;

  Future<MobileManifest> manifest() async {
    final response = await _api.request<Object?>(
      'GET',
      _api.apiUrl('/mobile/manifest/'),
      anonymous: true,
    );
    return MobileManifest.fromJson(jsonMap(response));
  }

  Future<MobileBootstrap> bootstrap() async {
    final response = await _api.request<Object?>(
      'GET',
      _api.apiUrl('/mobile/bootstrap/'),
    );
    return MobileBootstrap.fromJson(jsonMap(response));
  }
}
