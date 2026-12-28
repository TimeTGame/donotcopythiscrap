import 'package:sharix_mobile/src/core/models/mobile_models.dart';
import 'package:sharix_mobile/src/core/network/api_client.dart';
import 'package:sharix_mobile/src/core/utils/json.dart';

class ClientProfileRepository {
  ClientProfileRepository(this._api);

  final ApiClient _api;

  Future<PersonalClientContext> activate({
    required PersonalClientContext fallback,
  }) async {
    final response = jsonMap(
      await _api.request<Object?>(
        'POST',
        _api.apiUrl('/mobile/customer/personal-client/'),
      ),
    );
    return PersonalClientContext.fromJson(
      jsonMap(response['client']),
      user: _FallbackUserProfile(fallback.role),
      customerCapability: true,
    );
  }
}

class _FallbackUserProfile extends UserProfile {
  _FallbackUserProfile(bool role)
    : super(
        id: 0,
        username: '',
        displayName: '',
        email: '',
        phone: '',
        groups: role ? const ['METASERVICE-CLIENT'] : const [],
        raw: const {},
      );
}
