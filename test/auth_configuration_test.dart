import 'package:flutter_test/flutter_test.dart';
import 'package:sharix_mobile/src/auth/models/auth_policy.dart';
import 'package:sharix_mobile/src/auth/models/registration_models.dart';
import 'package:sharix_mobile/src/config/build_profile.dart';
import 'package:sharix_mobile/src/core/models/mobile_models.dart';

void main() {
  test('selected server manifest enables client registration', () {
    final profile = BuildProfile.fromMap({
      'application': {'topology': 'customer'},
      'features': {'customer': true, 'provider': false},
    });
    final manifest = MobileManifest.fromJson({
      'auth': {
        'registration': {
          'enabled': true,
          'visible': true,
          'role': 'client',
          'api_url': 'https://open.example/my/api/v1/auth/register/',
        },
      },
    });

    expect(
      clientRegistrationAvailable(profile: profile, manifest: manifest),
      isTrue,
    );
  });

  test('provider build never exposes client registration', () {
    final profile = BuildProfile.fromMap({
      'application': {'topology': 'provider'},
      'features': {'customer': false, 'provider': true},
    });
    final manifest = MobileManifest.fromJson({
      'auth': {
        'registration': {
          'enabled': true,
          'visible': true,
          'role': 'client',
          'api_url': 'https://open.example/my/api/v1/auth/register/',
        },
      },
    });

    expect(
      clientRegistrationAvailable(profile: profile, manifest: manifest),
      isFalse,
    );
  });

  test('fixed build auth is used when runtime manifest omits auth', () {
    final profile = BuildProfile.fromMap({
      'application': {'topology': 'unified'},
      'features': {'customer': true, 'provider': true},
      'auth': {
        'registration': {
          'enabled': true,
          'visible': true,
          'role': 'client',
          'api_url': 'https://open.example/my/api/v1/auth/register/',
        },
        'password_reset': {
          'enabled': true,
          'web_url': 'https://open.example/my/auth/reset-password/',
        },
      },
    });
    final manifest = MobileManifest.fromJson(const {});
    final effective = effectiveAuthConfiguration(
      profile: profile,
      manifest: manifest,
    );

    expect(effective.registration.canRegister, isTrue);
    expect(effective.passwordReset.canOpen, isTrue);
  });

  test('registration request always creates a local client request', () {
    const request = RegistrationRequest(
      lastName: 'Иванов',
      firstName: 'Иван',
      middleName: '',
      phoneNumber: '79990000000',
      email: 'user@example.org',
      password: 'password123',
    );

    expect(request.toJson()['sync_with_platform'], isTrue);
    expect(request.toJson()['password1'], 'password123');
    expect(request.toJson()['password2'], 'password123');
  });
}
