import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:sharix_mobile/src/config/build_profile.dart';
import 'package:sharix_mobile/src/core/network/api_client.dart';
import 'package:sharix_mobile/src/core/storage/secure_storage.dart';

/// Platform push transport without FlutterFire.
///
/// iOS obtains an APNs device token directly from UIKit. Android obtains an FCM
/// token through the native Firebase Messaging SDK. Both tokens are registered
/// through the authenticated ShariX Open backend, never directly with the push
/// gateway.
class PushService {
  PushService({
    required this.profile,
    required this.api,
    required this.storage,
  });

  static const MethodChannel _channel = MethodChannel('org.sharix.mobile/push');

  final BuildProfile profile;
  final ApiClient api;
  final SecureAppStorage storage;
  bool _initialized = false;
  bool _disposed = false;
  final _routes = StreamController<String>.broadcast();

  Stream<String> get routes => _routes.stream;

  Future<void> initialize() async {
    if (_initialized ||
        _disposed ||
        !profile.push.enabled ||
        profile.development.mockApi) {
      return;
    }
    if (!Platform.isIOS && !Platform.isAndroid) return;
    if (Platform.isAndroid && !profile.firebase.isAndroidConfigured) return;

    _channel.setMethodCallHandler(_handleNativeCall);
    final response = await _channel.invokeMapMethod<String, dynamic>(
      'initialize',
      <String, Object?>{
        if (Platform.isAndroid)
          'firebase': <String, Object?>{
            'api_key': profile.firebase.apiKey,
            'app_id': profile.firebase.appIdAndroid,
            'messaging_sender_id': profile.firebase.messagingSenderId,
            'project_id': profile.firebase.projectId,
            'storage_bucket': profile.firebase.storageBucket,
          },
      },
    );
    _initialized = true;

    final token = response?['token']?.toString().trim();
    if (token != null && token.isNotEmpty) await registerToken(token);

    final initial = _map(response?['initial_notification']);
    final initialRoute = routeFromPayload(initial);
    if (initialRoute != null) _routes.add(initialRoute);
  }

  Future<void> _handleNativeCall(MethodCall call) async {
    if (_disposed) return;
    switch (call.method) {
      case 'token':
        final token = call.arguments?.toString().trim();
        if (token != null && token.isNotEmpty) {
          try {
            await registerToken(token);
          } catch (_) {
            // Token registration is retried on the next authenticated startup.
          }
        }
        return;
      case 'notificationOpened':
        final route = routeFromPayload(_map(call.arguments));
        if (route != null) _routes.add(route);
        return;
      case 'registrationError':
        // Push registration failure must not block the application.
        return;
      default:
        return;
    }
  }

  Future<void> registerToken(String token) async {
    final installationId = await storage.installationId();
    await api.request<Object?>(
      'POST',
      api.apiUrl('/mobile/installations/'),
      data: {
        'installation_id': installationId,
        'app_code': profile.push.appCode,
        'platform': Platform.isIOS ? 'ios' : 'android',
        'push_token': token,
        'locale': Platform.localeName.split('_').first,
        'app_version': '0.1.0',
      },
    );
  }

  Future<void> unregister({String? authToken}) async {
    if (!profile.push.enabled || profile.development.mockApi) return;
    if (!Platform.isIOS && !Platform.isAndroid) return;
    final installationId = await storage.installationId();
    await api.request<Object?>(
      'DELETE',
      api.apiUrl('/mobile/installations/'),
      data: {
        'installation_id': installationId,
        'app_code': profile.push.appCode,
        'platform': Platform.isIOS ? 'ios' : 'android',
      },
      authToken: authToken,
    );
  }

  Future<void> dispose() async {
    _disposed = true;
    if (_initialized) {
      _channel.setMethodCallHandler(null);
    }
    await _routes.close();
  }

  static String? routeFromPayload(Map<String, dynamic> payload) {
    final sharix = _map(payload['sharix']);
    if ((payload['event'] ?? sharix['event']) == 'order.offer') {
      // A hint cannot authorize an action. Only a live XMPP offer can.
      return '/orders/available';
    }
    final raw =
        payload['route'] ??
        payload['deep_link'] ??
        sharix['route'] ??
        sharix['deep_link'];
    final value = raw?.toString().trim();
    if (value == null || value.isEmpty) return null;

    final uri = Uri.tryParse(value);
    if (uri != null && uri.scheme.toLowerCase() == 'sharix') {
      final segments = <String>[
        if (uri.host.isNotEmpty) uri.host,
        ...uri.pathSegments.where((segment) => segment.isNotEmpty),
      ];
      if (segments.isEmpty) return '/';
      final path = '/${segments.map(Uri.encodeComponent).join('/')}';
      return uri.hasQuery ? '$path?${uri.query}' : path;
    }
    return value.startsWith('/') ? value : '/$value';
  }

  static Map<String, dynamic> _map(Object? value) {
    if (value is Map) {
      return value.map((key, item) => MapEntry(key.toString(), item));
    }
    return const {};
  }
}
