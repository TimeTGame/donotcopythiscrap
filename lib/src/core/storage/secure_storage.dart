import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:uuid/uuid.dart';

class SecureAppStorage {
  SecureAppStorage([FlutterSecureStorage? storage])
    : _storage = storage ?? const FlutterSecureStorage();

  static const _apiToken = 'api_token';
  static const _xmppPassword = 'xmpp_password';
  static const _installationId = 'installation_id';
  static const _backendUrl = 'backend_url';

  final FlutterSecureStorage _storage;
  final Map<String, String> _memory = <String, String>{};

  Future<String?> readApiToken() => _read(_apiToken);
  Future<void> writeApiToken(String token) => _write(_apiToken, token);
  Future<String?> readXmppPassword() => _read(_xmppPassword);
  Future<String?> readBackendUrl() => _read(_backendUrl);
  Future<void> writeBackendUrl(String value) => _write(_backendUrl, value);
  Future<void> clearBackendUrl() => _delete(_backendUrl);
  Future<void> writeXmppPassword(String password) =>
      _write(_xmppPassword, password);

  Future<String> installationId() async {
    final existing = await _read(_installationId);
    if (existing != null && existing.isNotEmpty) return existing;
    final value = const Uuid().v4();
    await _write(_installationId, value);
    return value;
  }

  Future<void> clearSession() async {
    await _delete(_apiToken);
    await _delete(_xmppPassword);
  }

  Future<String?> readLocalValue(String key) => _read('local:$key');

  Future<void> writeLocalValue(String key, String value) =>
      _write('local:$key', value);

  Future<void> deleteLocalValue(String key) => _delete('local:$key');

  Future<String?> _read(String key) async {
    final cached = _memory[key];
    try {
      final value = await _storage.read(key: key);
      if (value != null && value.isNotEmpty) {
        _memory[key] = value;
        return value;
      }
    } catch (_) {
      // The in-memory value keeps the current session usable when a platform
      // keychain is temporarily unavailable or not configured yet.
    }
    return cached;
  }

  Future<void> _write(String key, String value) async {
    _memory[key] = value;
    try {
      await _storage.write(key: key, value: value);
    } catch (_) {
      // Persistence may be unavailable in a development build. The current
      // process still uses the in-memory value; production builds should have
      // the platform keychain configured.
    }
  }

  Future<void> _delete(String key) async {
    _memory.remove(key);
    try {
      await _storage.delete(key: key);
    } catch (_) {
      // Nothing else is required after the in-memory value is removed.
    }
  }
}
