import 'package:flutter_test/flutter_test.dart';
import 'package:sharix_mobile/src/orders/models/order_models.dart';

void main() {
  test('parses user and system order events without filtering', () {
    final userEvent = OrderEvent.fromJson({
      'id': 71,
      'date': '2026-08-04T07:30:00Z',
      'body': 'Исполнитель приступил к выполнению заказа.',
      'author': {
        'id': 18,
        'display_name': 'Иван Петров',
        'username': 'provider18',
      },
    });
    final systemEvent = OrderEvent.fromJson({
      'id': 72,
      'date': '2026-08-04T07:31:00Z',
      'body': '',
      'author': null,
    });

    expect(userEvent.author?.label, 'Иван Петров');
    expect(userEvent.date?.isUtc, isTrue);
    expect(systemEvent.author, isNull);
    expect(systemEvent.body, isEmpty);
  });

  test('parses explicit order schedule fields', () {
    final order = OrderModel.fromJson({
      'id': 7,
      'title': 'Запланированный заказ',
      'status_code': 'BOOKED',
      'service': {'id': 2, 'name': 'Услуга'},
      'asap': false,
      'time_start': '2026-08-05T09:00:00+03:00',
      'time_finish_placed': '2026-08-05T11:00:00+03:00',
      'time_finish_predicted': '2026-08-05T10:45:00+03:00',
    });

    expect(order.asap, isFalse);
    expect(order.timeStart?.toUtc(), DateTime.utc(2026, 8, 5, 6));
    expect(order.timeFinishPlaced?.toUtc(), DateTime.utc(2026, 8, 5, 8));
    expect(order.plannedFinish?.toUtc(), DateTime.utc(2026, 8, 5, 7, 45));
  });
}
