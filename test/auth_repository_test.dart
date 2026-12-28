import 'package:flutter_test/flutter_test.dart';
import 'package:sharix_mobile/src/auth/data/auth_repository.dart';

void main() {
  group('AuthRepository.sameOriginEndpoint', () {
    const base = 'https://testopen1.sharix-app.org';

    test('accepts an https registration address on the same origin', () {
      final endpoint = AuthRepository.sameOriginEndpoint(
        base,
        'https://testopen1.sharix-app.org/my/api/v1/auth/register/',
      );
      expect(endpoint.scheme, 'https');
      expect(endpoint.host, 'testopen1.sharix-app.org');
    });

    test('upgrades an http registration address to the https API scheme', () {
      final endpoint = AuthRepository.sameOriginEndpoint(
        base,
        'http://testopen1.sharix-app.org/my/api/v1/auth/register/',
      );
      expect(endpoint.scheme, 'https');
      expect(endpoint.host, 'testopen1.sharix-app.org');
      expect(endpoint.path, '/my/api/v1/auth/register/');
    });

    test('rejects a registration address on a different host', () {
      expect(
        () => AuthRepository.sameOriginEndpoint(
          base,
          'https://other.example/my/api/v1/auth/register/',
        ),
        throwsFormatException,
      );
    });

    test('rejects a downgrade from https API to an http endpoint', () {
      final httpBase = 'http://api.example.org';
      expect(
        () => AuthRepository.sameOriginEndpoint(
          httpBase,
          'https://api.example.org/my/api/v1/auth/register/',
        ),
        throwsFormatException,
      );
    });

    test('rejects an unparsable address', () {
      expect(
        () => AuthRepository.sameOriginEndpoint(base, 'not a url'),
        throwsFormatException,
      );
    });
  });
}
