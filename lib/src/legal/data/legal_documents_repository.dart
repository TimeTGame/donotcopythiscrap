import 'package:sharix_mobile/src/core/network/api_client.dart';
import 'package:sharix_mobile/src/core/utils/json.dart';
import 'package:sharix_mobile/src/legal/models/legal_document_models.dart';

class LegalDocumentsRepository {
  LegalDocumentsRepository(this._api);

  final ApiClient _api;

  Future<LegalDocumentCollection> list(String apiPath) async {
    final response = jsonMap(
      await _api.request<Object?>('GET', _api.apiUrl(_normalized(apiPath))),
    );
    return LegalDocumentCollection.fromJson(response);
  }

  Future<LegalDocumentResult> document(String apiPath, String code) async {
    final response = jsonMap(
      await _api.request<Object?>(
        'GET',
        _api.apiUrl('${_normalized(apiPath)}${Uri.encodeComponent(code)}/'),
      ),
    );
    return LegalDocumentResult.fromJson(response);
  }

  String _normalized(String path) => path.endsWith('/') ? path : '$path/';
}
