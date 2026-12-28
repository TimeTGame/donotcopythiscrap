import 'package:sharix_mobile/src/core/network/api_client.dart';
import 'package:sharix_mobile/src/core/utils/json.dart';
import 'package:sharix_mobile/src/resources/models/resource_models.dart';

class ResourcesRepository {
  ResourcesRepository(this._api);
  final ApiClient _api;

  Future<MobileResourcesPayload> list() async =>
      MobileResourcesPayload.fromJson(
        await _api.request<Object?>('GET', _api.apiUrl('/mobile/resources/')),
      );

  Future<Map<String, dynamic>> detail(int id) async => jsonMap(
    await _api.request<Object?>('GET', _api.apiUrl('/mobile/resources/$id/')),
  );

  Future<Map<String, dynamic>> createSchema({String? resourceType}) async =>
      jsonMap(
        await _api.request<Object?>(
          'GET',
          _api.apiUrl('/mobile/resources/create-schema/'),
          query: {
            if (resourceType != null && resourceType.isNotEmpty)
              'resource_type': resourceType,
          },
        ),
      );

  Future<Map<String, dynamic>> create(Map<String, dynamic> payload) async =>
      jsonMap(
        await _api.request<Object?>(
          'POST',
          _api.apiUrl('/mobile/resources/'),
          data: payload,
        ),
      );

  Future<Map<String, dynamic>> update(
    int id,
    Map<String, dynamic> payload,
  ) async => jsonMap(
    await _api.request<Object?>(
      'PATCH',
      _api.apiUrl('/mobile/resources/$id/'),
      data: payload,
    ),
  );
}
