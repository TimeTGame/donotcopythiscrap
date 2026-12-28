import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:image_picker/image_picker.dart';
import 'package:sharix_mobile/src/core/network/api_client.dart';
import 'package:sharix_mobile/src/core/network/api_exception.dart';

class AvatarRepository {
  AvatarRepository(this._client, {ImagePicker? picker})
    : _picker = picker ?? ImagePicker();

  final ApiClient _client;
  final ImagePicker _picker;

  String get _url => _client.apiUrl('/mobile/profile/avatar/');

  Future<Uint8List?> load() async {
    try {
      final response = await _client.dio.get<List<int>>(
        _url,
        options: Options(
          responseType: ResponseType.bytes,
          validateStatus: (status) => status == 200 || status == 204,
        ),
      );
      if (response.statusCode == 204 || response.data == null) return null;
      return Uint8List.fromList(response.data!);
    } on DioException catch (error) {
      throw ApiException.fromDio(error);
    }
  }

  Future<bool> pickAndUploadFromGallery() async {
    final selected = await _picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 512,
      maxHeight: 512,
      imageQuality: 82,
      requestFullMetadata: false,
    );
    if (selected == null) return false;

    final bytes = await selected.readAsBytes();
    final form = FormData.fromMap({
      'avatar': MultipartFile.fromBytes(bytes, filename: 'avatar.jpg'),
    });
    await _client.request<Map<String, dynamic>>('POST', _url, data: form);
    return true;
  }

  Future<void> delete() =>
      _client.request<Map<String, dynamic>>('DELETE', _url);
}
