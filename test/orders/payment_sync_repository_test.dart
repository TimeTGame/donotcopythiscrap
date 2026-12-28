import 'package:flutter_test/flutter_test.dart';
import 'package:sharix_mobile/src/core/network/api_client.dart';
import 'package:sharix_mobile/src/orders/data/orders_repository.dart';

class RecordingApi implements ApiClient {
  String? method;
  String? path;

  @override
  String apiUrl(String path) => '/api$path';

  @override
  Future<T> request<T>(
    String method,
    String url, {
    Object? data,
    Map<String, dynamic>? query,
    bool anonymous = false,
    String? authToken,
    Map<String, dynamic>? headers,
  }) async {
    this.method = method;
    path = url;
    return <String, dynamic>{'success': true} as T;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('payment reconciliation is an explicit POST command', () async {
    final api = RecordingApi();
    final result = await OrdersRepository(api).syncPayment(70);
    expect(api.method, 'POST');
    expect(api.path, '/api/orders/70/payment/status-sync/');
    expect(result['success'], isTrue);
  });
}
