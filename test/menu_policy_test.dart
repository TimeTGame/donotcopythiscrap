import 'package:flutter_test/flutter_test.dart';
import 'package:sharix_mobile/generated/l10n/app_localizations_ru.dart';
import 'package:sharix_mobile/src/app/menu_policy.dart';
import 'package:sharix_mobile/src/config/build_profile.dart';
import 'package:sharix_mobile/src/core/models/mobile_models.dart';
import 'package:sharix_mobile/src/core/presentation/terminology.dart';

void main() {
  final l10n = AppLocalizationsRu();
  test(
    'unified topology merges customer and provider destinations without mode switch',
    () {
      final profile = BuildProfile.fromMap({
        'application': {'topology': 'unified'},
        'features': {'customer': true, 'provider': true},
      });
      final bootstrap = MobileBootstrap.fromJson({
        'user': {
          'id': 1,
          'username': '1001',
          'groups': ['client', 'provider'],
        },
        'roles': ['client', 'provider'],
        'scopes': ['client_current', 'provider_available'],
      });
      final paths =
          buildDestinations(
            profile,
            bootstrap,
            l10n,
          ).map((item) => item.path).toSet();
      expect(paths, contains('/order/new'));
      expect(paths, contains('/orders/client'));
      expect(paths, contains('/orders/available'));
      expect(paths, contains('/orders/assigned'));
    },
  );

  test(
    'xmpp-enabled menu exposes notifications separately from support chat',
    () {
      final profile = BuildProfile.fromMap({
        'application': {'topology': 'unified'},
        'features': {'customer': true, 'provider': true},
        'xmpp': {'enabled': true},
      });
      final bootstrap = MobileBootstrap.fromJson({
        'user': {
          'id': 1,
          'username': '1001',
          'groups': ['client'],
        },
        'roles': ['client'],
        'scopes': ['client_current'],
        'xmpp': {'enabled': true},
      });
      final paths =
          buildDestinations(
            profile,
            bootstrap,
            l10n,
          ).map((item) => item.path).toList();

      expect(paths, contains('/notifications'));
      expect(paths, contains('/support'));
      expect(
        paths.indexOf('/notifications'),
        lessThan(paths.indexOf('/support')),
      );
    },
  );

  test(
    'notifications are common to customer provider and unified XMPP builds',
    () {
      for (final topology in ['customer', 'provider', 'unified']) {
        final profile = BuildProfile.fromMap({
          'application': {'topology': topology},
          'features': {'customer': true, 'provider': true},
          'xmpp': {'enabled': true},
        });
        final bootstrap = MobileBootstrap.fromJson({
          'user': {
            'id': 1,
            'username': '1001',
            'groups': ['client', 'provider'],
          },
          'roles': ['client', 'provider'],
          'scopes': ['client_current', 'provider_available'],
          'xmpp': {'enabled': true},
        });
        final paths = buildDestinations(
          profile,
          bootstrap,
          l10n,
        ).map((item) => item.path);
        expect(paths, contains('/notifications'), reason: topology);
      }
    },
  );
  test('server terminology changes provider menu labels per manifest', () {
    final profile = BuildProfile.fromMap({
      'application': {'topology': 'provider'},
      'features': {'provider': true},
    });
    final bootstrap = MobileBootstrap.fromJson({
      'user': {
        'id': 1,
        'username': '1001',
        'groups': ['provider'],
      },
      'roles': ['provider'],
      'scopes': ['provider_available'],
    });
    final manifest = MobileManifest.fromJson({
      'features': {'provider': true, 'resources': true},
      'terminology': {
        'terms': {
          'service_offer': {'plural': 'Заявки специалистов'},
          'resource': {'plural': 'Инструменты'},
        },
      },
    });

    final destinations = buildDestinations(profile, bootstrap, l10n, manifest);
    expect(
      destinations.firstWhere((item) => item.path == '/provider').label,
      'Мои заявки специалистов',
    );
    expect(
      destinations.firstWhere((item) => item.path == '/resources').label,
      'Мои инструменты',
    );
  });

  test('terminology aliases are per-manifest and empty values fall back', () {
    final first = MobileManifest.fromJson({
      'terminology': {
        'terms': {
          'executor': {'singular': 'Специалист'},
        },
      },
    });
    final second = MobileManifest.fromJson({
      'terminology': {
        'terms': {
          'executor': {'singular': 'Эксперт'},
        },
      },
    });
    final empty = MobileManifest.fromJson({
      'terminology': {
        'terms': {
          'executor': {'singular': ''},
        },
      },
    });

    expect(
      manifestTerm(first, 'executor', 'singular', fallback: 'Исполнитель'),
      'Специалист',
    );
    expect(
      manifestTerm(second, 'executor', 'singular', fallback: 'Исполнитель'),
      'Эксперт',
    );
    expect(
      manifestTerm(empty, 'executor', 'singular', fallback: 'Исполнитель'),
      'Исполнитель',
    );
    expect(
      manifestTerm(null, 'executor', 'singular', fallback: 'Исполнитель'),
      'Исполнитель',
    );

    expect(
      manifestTerm(
        first,
        'executor',
        'singular',
        fallback: 'Executor',
        locale: 'en',
      ),
      'Executor',
      reason:
          'legacy Stage-12 aliases are Russian and must not leak into English',
    );

    final localized = MobileManifest.fromJson({
      'terminology': {
        'terms': {
          'executor': {'singular': 'Специалист'},
        },
        'locales': {
          'en': {
            'terms': {
              'executor': {'singular': 'Specialist'},
            },
          },
        },
      },
    });
    expect(
      manifestTerm(
        localized,
        'executor',
        'singular',
        fallback: 'Executor',
        locale: 'en',
      ),
      'Specialist',
    );
  });
}
