import 'package:sharix_mobile/src/core/network/api_client.dart';
import 'package:sharix_mobile/src/messaging/models/support_models.dart';

class SupportRepository {
  SupportRepository(this._api);

  final ApiClient _api;

  Future<SupportConversationsPayload> conversations() async =>
      SupportConversationsPayload.fromJson(
        await _api.request<Object?>(
          'GET',
          _api.apiUrl('/mobile/support/conversations/'),
        ),
      );
}
