import 'package:flutter_test/flutter_test.dart';
import 'package:sharix_mobile/src/config/build_profile.dart';
import 'package:sharix_mobile/src/core/models/mobile_models.dart';
import 'package:sharix_mobile/src/messaging/models/messaging_models.dart';

void main() {
  test('uses XMPP and room settings returned by selected server', () {
    final profile = BuildProfile.fromMap({
      'application': {'topology': 'unified'},
      'service': {'code': 'open'},
      'xmpp': {
        'enabled': true,
        'host': '',
        'domain': '',
        'muc_domain': '',
        'resource_prefix': 'sharix-mobile',
      },
    });
    final manifest = MobileManifest.fromJson({
      'schema_version': 1,
      'service': {'code': 'Sports Open'},
      'features': {'xmpp': true},
    });
    final bootstrap = MobileBootstrap.fromJson({
      'user': {'id': 1, 'username': 'client'},
      'capabilities': {'customer_mode': true},
      'xmpp': {
        'enabled': true,
        'connection_host': 'ej.sports.example.org',
        // Legacy/server-side port must not pin the mobile transport.
        'port': 5223,
        'require_ssl': true,
        'domain': 'sports.example.org',
        'muc_service': 'conference.sports.example.org',
        'room_base_pattern': 'order_sports_open_{order_id}',
      },
    });

    final config = RuntimeXmppConfig.fromSession(
      profile: profile,
      manifest: manifest,
      bootstrap: bootstrap,
    );
    final convention = OrderRoomConvention(config);

    expect(config.enabled, isTrue);
    expect(config.host, isEmpty);
    expect(config.port, 0);
    expect(config.connectionTlsMode, 'auto');
    expect(config.domain, 'sports.example.org');
    expect(config.mucDomain, 'conference.sports.example.org');
    expect(
      convention.roomJid(42, 'client_provider'),
      'order_sports_open_42_client_provider@conference.sports.example.org',
    );
    expect(
      convention.roomJid(42, 'order_location'),
      'order_sports_open_42_order_location@conference.sports.example.org',
    );
  });

  test('uses only a complete explicit mobile XMPP transport override', () {
    final profile = BuildProfile.fromMap({
      'application': {'topology': 'unified'},
      'service': {'code': 'open'},
      'xmpp': {'enabled': true},
    });
    final bootstrap = MobileBootstrap.fromJson({
      'user': {'id': 1, 'username': 'client'},
      'xmpp': {
        'enabled': true,
        'domain': 'example.org',
        'muc_service': 'conference.example.org',
        'connection_host': 'edge.example.org',
        'connection_port': 443,
        'connection_tls_mode': 'direct_tls',
      },
    });

    final config = RuntimeXmppConfig.fromSession(
      profile: profile,
      bootstrap: bootstrap,
    );

    expect(config.enabled, isTrue);
    expect(config.host, 'edge.example.org');
    expect(config.port, 443);
    expect(config.connectionTlsMode, 'direct_tls');
  });

  test('does not enable XMPP before authenticated bootstrap is loaded', () {
    final profile = BuildProfile.fromMap({
      'application': {'topology': 'customer'},
      'xmpp': {
        'enabled': true,
        'host': 'static.example.org',
        'domain': 'static.example.org',
        'muc_domain': 'conference.static.example.org',
      },
    });

    final config = RuntimeXmppConfig.fromSession(profile: profile);

    expect(config.enabled, isFalse);
  });
}
