import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sharix_mobile/src/core/models/service_logo_uri.dart';

import '../tool/launcher_branding.dart';

void main() {
  test('resolve same-host artwork through the HTTPS endpoint', () {
    const root = 'https://example.org';
    for (final url in [
      '/media/logo.png',
      'http://example.org/media/logo.png',
    ]) {
      expect(serviceLogoUri(root, url).toString(), '$root/media/logo.png');
    }
    for (final url in [
      'https://cdn.example.org/art.png',
      'http://example.org:8080/a',
      'http://other.example.org/b',
    ]) {
      expect(serviceLogoUri(root, url).toString(), url);
    }
    expect(
      serviceLogoUri(
        'https://example.org:444',
        'http://example.org/a',
      ).toString(),
      'https://example.org:444/a',
    );
  });
  final catalog =
      jsonDecode(File('tool/launcher_icons/catalog.json').readAsStringSync())
          as Map;
  Map<String, dynamic> profile(String id) => {
    'identity': {'ios_bundle_id': id, 'android_application_id': id},
    'application': {
      'code': catalog[id]['code'],
      'topology': catalog[id]['topology'],
      'display_name': 'Display Staff',
    },
    'backend': {'base_url': catalog[id]['origin']},
  };
  test('store identities preserve profile names and role artwork', () {
    const overrides = {
      'com.sharix.drive.pro': 'monochrome',
      'com.sharix.drive.staff': 'blueInk',
      'com.sharix.assist.staff': 'tealInk',
      'com.sharix.sports.staff': 'monochrome',
      'com.sharix.mediation.pro': 'split',
      'com.sharix.mediation.staff': 'monochrome',
    };
    expect(catalog.keys, containsAll(overrides.keys));
    for (final id in catalog.keys.cast<String>()) {
      final brand = LauncherBranding.forProfile(profile(id))!;
      expect(brand.label, 'Display Staff');
      expect(brand.style, overrides[id] ?? 'source', reason: id);
    }
    expect(
      LauncherBranding.forProfile(
        profile('com.sharix.assist.pro'),
      )!.master!.path,
      endsWith('assist-provider-original.png'),
    );
  });
  test('LivingTickets uses distinct approved masters for both roles', () {
    for (final entry
        in const {
          'com.sharix.livingtickets': 'customer',
          'com.sharix.livingtickets.pro': 'provider',
        }.entries) {
      final p = profile(entry.key);
      p['backend']['base_url'] = 'https://livingtickets.ru';
      p['application']['code'] = 'livingtickets_${entry.value}';
      p['application']['topology'] = entry.value;
      final brand = LauncherBranding.forProfile(p)!;
      expect(brand.fullBleed, isTrue);
      expect(
        brand.master!.path,
        'tool/launcher_icons/livingtickets-${entry.value}.png',
      );
    }
  });
  test('Coop and Office select the correct launcher for each role', () {
    for (final (id, service, role) in const [
      ('com.sharix.coop', 'coop', 'unified'),
      ('com.sharix.office', 'office', 'customer'),
      ('com.sharix.office.pro', 'office', 'provider'),
    ]) {
      final p = profile(id);
      p['backend']['base_url'] = 'https://$service.sharix-app.org';
      p['application']['code'] = '${service}_$role';
      p['application']['topology'] = role;
      final brand = LauncherBranding.forProfile(p)!;
      expect(brand.fullBleed, isTrue);
      expect(brand.master!.path, 'tool/launcher_icons/$service-$role.png');
    }
  });
  test('other endpoints stay independent and mixed role IDs fail closed', () {
    final p = profile('com.sharix.drive');
    p['backend']['base_url'] = 'https://example.org';
    expect(LauncherBranding.forProfile(p), isNull);
    final mismatch = profile('com.sharix.drive');
    mismatch['identity']['android_application_id'] = 'com.sharix.assist';
    expect(() => LauncherBranding.forProfile(mismatch), throwsFormatException);
  });
}
