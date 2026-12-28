// GENERATED FILE. DO NOT EDIT.
// Source: profiles/testopen1_unified.yaml

import 'package:sharix_mobile/src/config/build_profile.dart';

const generatedTicketsEnabled = true;
const generatedStaffEnabled = true;

final BuildProfile generatedBuildProfile = BuildProfile.fromJsonString(r'''
{
  "schema_version": 1,
  "application": {
    "code": "testopen1",
    "topology": "unified",
    "display_name": "ShariX Open Test",
    "default_locale": "ru"
  },
  "identity": {
    "android_application_id": "org.sharix.open.test.unified",
    "ios_bundle_id": "org.sharix.open.test.unified",
    "ios_minimum_version": "15.0"
  },
  "service": {
    "code": "open"
  },
  "backend": {
    "base_url": "https://testopen1.sharix-app.org",
    "api_path": "/dbsynce/api/v1",
    "auth_path": "/my/api/v1/auth",
    "connect_timeout_seconds": 20,
    "receive_timeout_seconds": 30
  },
  "xmpp": {
    "enabled": true,
    "host": "",
    "port": 0,
    "connection_tls_mode": "auto",
    "domain": "ej.testopen1.sharix-app.org",
    "muc_domain": "chat.ej.testopen1.sharix-app.org",
    "require_ssl": true,
    "use_stream_management": true,
    "automatic_reconnection": true,
    "auth_mode": "same_as_platform",
    "resource_prefix": "sharix-mobile"
  },
  "push": {
    "enabled": false,
    "app_code": "testopen1_unified"
  },
  "features": {
    "customer": true,
    "provider": true,
    "tickets": true,
    "staff": true,
    "constructor": true,
    "payments": true,
    "rating": true,
    "maps": true,
    "background_location": true,
    "voice_messages": false,
    "bluetooth": false
  },
  "maps": {
    "tile_url": "https://tile.openstreetmap.org/{z}/{x}/{y}.png",
    "attribution": "OpenStreetMap contributors",
    "initial_latitude": 55.751244,
    "initial_longitude": 37.618423,
    "initial_zoom": 13
  },
  "branding": {
    "logo_url": ""
  },
  "firebase": {
    "api_key": "",
    "app_id_android": "",
    "app_id_ios": "",
    "messaging_sender_id": "",
    "project_id": "",
    "storage_bucket": "",
    "ios_bundle_id": "org.sharix.open.test.unified"
  },
  "location": {
    "distance_filter_meters": 15,
    "interval_seconds": 10,
    "foreground_notification_title": "Выполняется заказ",
    "foreground_notification_text": "Геопозиция передаётся участникам заказа"
  },
  "development": {
    "mock_api": false,
    "log_http": true,
    "log_xmpp": false
  }
}
''');
