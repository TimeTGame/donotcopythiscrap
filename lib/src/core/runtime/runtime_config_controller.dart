import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sharix_mobile/src/core/models/mobile_models.dart';
import 'package:sharix_mobile/src/core/models/service_logo_uri.dart';
import 'package:sharix_mobile/src/core/providers/base_providers.dart';

class RuntimeConfigSnapshot {
  const RuntimeConfigSnapshot.selectionRequired()
    : baseUrl = '',
      manifest = null,
      logoPath = '',
      selectionRequired = true;

  const RuntimeConfigSnapshot.configured({
    required this.baseUrl,
    required this.manifest,
    required this.logoPath,
  }) : selectionRequired = false;

  final String baseUrl;
  final MobileManifest? manifest;
  final String logoPath;
  final bool selectionRequired;

  bool get configured => !selectionRequired && manifest != null;
}

class RuntimeConfigController extends AsyncNotifier<RuntimeConfigSnapshot> {
  @override
  Future<RuntimeConfigSnapshot> build() async {
    final profile = ref.read(buildProfileProvider);
    final storage = ref.read(secureStorageProvider);
    final selected =
        profile.development.remoteDemo
            ? await storage.readBackendUrl()
            : profile.backend.baseUrl;
    if (profile.development.remoteDemo &&
        (selected == null || selected.isEmpty)) {
      return const RuntimeConfigSnapshot.selectionRequired();
    }
    return _load(selected!);
  }

  Future<void> selectServer(String source) async {
    final baseUrl = normalizeServerOrigin(source);
    final api = ref.read(apiClientProvider);
    final oldBaseUrl = api.baseUrl;
    api.configureBaseUrl(baseUrl);
    try {
      final snapshot = await _load(baseUrl, allowCache: false);
      final storage = ref.read(secureStorageProvider);
      await storage.clearSession();
      await storage.writeBackendUrl(baseUrl);
      state = AsyncData(snapshot);
    } catch (_) {
      api.configureBaseUrl(oldBaseUrl);
      rethrow;
    }
  }

  Future<void> clearSelectedServer() async {
    final storage = ref.read(secureStorageProvider);
    await storage.clearSession();
    await storage.clearBackendUrl();
    state = const AsyncData(RuntimeConfigSnapshot.selectionRequired());
  }

  Future<void> retry() async {
    final profile = ref.read(buildProfileProvider);
    final storage = ref.read(secureStorageProvider);
    final selected =
        profile.development.remoteDemo
            ? await storage.readBackendUrl()
            : profile.backend.baseUrl;
    if (profile.development.remoteDemo &&
        (selected == null || selected.isEmpty)) {
      state = const AsyncData(RuntimeConfigSnapshot.selectionRequired());
      return;
    }
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => _load(selected!));
  }

  Future<RuntimeConfigSnapshot> _load(
    String baseUrl, {
    bool allowCache = true,
  }) async {
    final api = ref.read(apiClientProvider)..configureBaseUrl(baseUrl);
    final cache = ref.read(manifestCacheProvider);
    final cached = allowCache ? await cache.read(baseUrl) : null;
    try {
      final response = await api.request<Object?>(
        'GET',
        api.apiUrl('/mobile/manifest/'),
        anonymous: true,
      );
      if (response is! Map) {
        throw const FormatException('Сервер вернул некорректный manifest');
      }
      final raw = response.cast<String, dynamic>();
      final manifest = _parseManifest(raw, baseUrl);
      List<int>? logoBytes;
      if (manifest.logoUrl.isNotEmpty) {
        try {
          final logoResponse = await api.dio.get<List<int>>(
            manifest.logoUrl,
            options: Options(
              responseType: ResponseType.bytes,
              extra: const {'anonymous': true},
            ),
          );
          logoBytes = logoResponse.data;
        } catch (_) {
          logoBytes = null;
        }
      }
      final logoPath = await cache.write(
        baseUrl: baseUrl,
        manifest: raw,
        logoBytes: logoBytes,
      );
      return RuntimeConfigSnapshot.configured(
        baseUrl: baseUrl,
        manifest: manifest,
        logoPath: logoPath,
      );
    } catch (_) {
      if (cached == null) rethrow;
      return RuntimeConfigSnapshot.configured(
        baseUrl: baseUrl,
        manifest: _parseManifest(cached.json, baseUrl),
        logoPath: cached.logoPath,
      );
    }
  }
}

MobileManifest _parseManifest(Map<String, dynamic> raw, String baseUrl) {
  if (raw['schema_version'] != 2 ||
      raw['contract'] != 'sharix.mobile.manifest') {
    throw const FormatException(
      'Сервер не поддерживает текущий mobile manifest',
    );
  }
  final branding = raw['branding'];
  if (branding is Map && branding['logo_url'] is String) {
    final url = (branding['logo_url'] as String).trim();
    if (url.isNotEmpty && Uri.tryParse(url) != null) {
      return MobileManifest.fromJson({
        ...raw,
        'branding': {
          ...branding,
          'logo_url': serviceLogoUri(baseUrl, url).toString(),
        },
      });
    }
  }
  return MobileManifest.fromJson(raw);
}

final runtimeConfigControllerProvider =
    AsyncNotifierProvider<RuntimeConfigController, RuntimeConfigSnapshot>(
      RuntimeConfigController.new,
    );

String normalizeServerOrigin(String source) {
  final uri = Uri.tryParse(source.trim());
  if (uri == null ||
      !uri.hasScheme ||
      !uri.hasAuthority ||
      uri.host.isEmpty ||
      uri.userInfo.isNotEmpty ||
      uri.query.isNotEmpty ||
      uri.fragment.isNotEmpty ||
      (uri.path.isNotEmpty && uri.path != '/')) {
    throw const FormatException(
      'Укажите только адрес сервера, например https://example.org',
    );
  }
  if (uri.scheme != 'https' &&
      !(uri.scheme == 'http' &&
          (uri.host == 'localhost' || uri.host == '127.0.0.1'))) {
    throw const FormatException('Для удалённого сервера требуется HTTPS');
  }
  return uri
      .replace(path: '', query: null, fragment: null)
      .toString()
      .replaceAll(RegExp(r'/+$'), '');
}
