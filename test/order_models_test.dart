import 'package:flutter_test/flutter_test.dart';
import 'package:sharix_mobile/src/core/models/mobile_models.dart';
import 'package:sharix_mobile/src/location/models/order_location_models.dart';
import 'package:sharix_mobile/src/orders/models/order_models.dart';
import 'package:sharix_mobile/src/orders/models/order_execution_models.dart';

void main() {
  test('parses backend-driven actions and coordinates', () {
    final order = OrderModel.fromJson({
      'id': 7,
      'title': 'Заказ',
      'status_code': 'PROCESS',
      'status_name': 'Выполняется',
      'service': {'id': 2, 'name': 'Услуга'},
      'location_start': {'latitude': 55.7, 'longitude': 37.6},
      'available_actions': [
        {'code': 'finish', 'title': 'Завершить'},
      ],
    });
    expect(order.id, 7);
    expect(order.locationStart?.latitude, 55.7);
    expect(order.actions.single.code, 'finish');
  });

  test('reads server-owned active-order concurrency policy', () {
    final concurrent = OrderModel.fromJson({
      'id': 71,
      'status_code': 'PROCESS',
      'service': {'id': 2, 'name': 'Услуга'},
      'policy': {
        'active_order_concurrency': {
          'service_allows_multiple': true,
          'category_allows_multiple': false,
          'conflict_scope': 'category',
        },
      },
    });
    final legacy = OrderModel.fromJson({
      'id': 72,
      'status_code': 'PROCESS',
      'service': {'id': 2, 'name': 'Услуга'},
    });

    expect(concurrent.serviceAllowsMultipleActiveOrders, isTrue);
    expect(concurrent.activeOrderConcurrency['conflict_scope'], 'category');
    expect(concurrent.usesExclusiveActiveOrderShell, isFalse);
    expect(legacy.serviceAllowsMultipleActiveOrders, isFalse);
    expect(legacy.usesExclusiveActiveOrderShell, isTrue);
  });

  test('parses actual finish separately from planned finish', () {
    final order = OrderModel.fromJson({
      'id': 8,
      'status_code': 'DONE',
      'service': {'id': 2, 'name': 'Услуга'},
      'time_finish_placed': '2026-08-08T10:00:00+03:00',
      'time_finish_predicted': '2026-08-08T10:15:00+03:00',
      'time_finish_real': '2026-08-08T10:07:00+03:00',
    });

    expect(order.timeFinishReal, DateTime.parse('2026-08-08T10:07:00+03:00'));
    expect(order.plannedFinish, DateTime.parse('2026-08-08T10:15:00+03:00'));
  });

  test('orders preferred provider options before ordinary options', () {
    final options = OrderCreationOptions.fromJson({
      'contexts': {
        'personal': {'available': true},
        'corporate': {'enabled': false, 'clients': const []},
      },
      'selected': {'service_id': 11},
      'categories': const [],
      'services': const [],
      'providers': [
        {
          'id': 23,
          'title': 'Обычный исполнитель',
          'service_id': 11,
          'is_preferred': false,
        },
        {
          'id': 22,
          'title': 'Второй предпочтительный',
          'service_id': 11,
          'is_preferred': true,
          'preference_position': 2,
        },
        {
          'id': 20,
          'title': 'Первый предпочтительный',
          'service_id': 11,
          'is_preferred': true,
          'preference_position': 1,
        },
      ],
      'errors': const [],
    });

    expect(options.providers.map((item) => item.id), [20, 22, 23]);
    expect(options.providers.first.isPreferred, isTrue);
    expect(options.providers.first.preferencePosition, 1);
  });

  test('sends provider id only for explicit provider selection', () {
    const automaticDraft = CreateOrderDraft(
      serviceId: 11,
      title: 'Заказ',
      addressStart: 'Адрес начала',
      addressFinish: 'Адрес завершения',
    );
    const selectedDraft = CreateOrderDraft(
      serviceId: 11,
      providerId: 20,
      title: 'Заказ',
      addressStart: 'Адрес начала',
      addressFinish: 'Адрес завершения',
    );

    expect(automaticDraft.toJson().containsKey('provider_id'), isFalse);
    expect(selectedDraft.toJson()['provider_id'], 20);
  });

  test('serializes scheduled start and desired finish in UTC', () {
    final draft = CreateOrderDraft(
      serviceId: 11,
      title: 'Запланированный заказ',
      addressStart: 'Адрес начала',
      addressFinish: 'Адрес завершения',
      timeStart: DateTime.parse('2026-08-05T12:30:00+03:00'),
      timeFinishPlaced: DateTime.parse('2026-08-05T14:00:00+03:00'),
    );

    expect(draft.toJson()['time_start'], '2026-08-05T09:30:00.000Z');
    expect(draft.toJson()['time_finish_placed'], '2026-08-05T11:00:00.000Z');
  });

  test('serializes resource id for a prefilled provider offer', () {
    const draft = CreateOrderDraft(
      serviceId: 11,
      providerId: 20,
      resourceId: 501,
      title: 'Заказ по предложению',
      addressStart: 'Адрес начала',
      addressFinish: 'Адрес завершения',
    );

    expect(draft.toJson()['provider_id'], 20);
    expect(draft.toJson()['resource_id'], 501);
  });

  test('parses selected resource in creation options', () {
    final options = OrderCreationOptions.fromJson({
      'contexts': {
        'personal': {'available': true},
        'corporate': {'enabled': false, 'clients': const []},
      },
      'selected': {
        'service_category_id': 1,
        'service_id': 11,
        'provider_id': 20,
        'resource_id': 501,
      },
      'categories': const [],
      'services': const [],
      'providers': const [],
      'errors': const [],
    });

    expect(options.selectedResourceId, 501);
  });

  test('omits schedule fields for an ASAP order', () {
    const draft = CreateOrderDraft(
      serviceId: 11,
      title: 'Срочный заказ',
      addressStart: 'Адрес',
      addressFinish: 'Адрес',
    );

    expect(draft.toJson().containsKey('time_start'), isFalse);
    expect(draft.toJson().containsKey('time_finish_placed'), isFalse);
  });

  test('uses approximate location before the configured precise window', () {
    final order = OrderModel.fromJson({
      'id': 46,
      'status_code': 'PRE_START',
      'service': {'id': 11, 'name': 'Поездка'},
      'location_type': '1',
      'time_start':
          DateTime.now()
              .add(const Duration(minutes: 30))
              .toUtc()
              .toIso8601String(),
    });
    const config = MobileOrderLocationConfig(
      enabled: true,
      roomType: 'order_location',
      approximateRadiusMeters: 1000,
      preStartIntervalSeconds: 300,
      preciseBeforeStartSeconds: 900,
      preciseIntervalSeconds: 10,
      distanceFilterMeters: 15,
      track: MobileOrderLocationTrackConfig(
        enabled: false,
        uploadIntervalSeconds: 300,
        minPointIntervalSeconds: 10,
        maxFileSizeMb: 10,
        endpointTemplate:
            '/dbsynce/api/v1/mobile/orders/{order_id}/provider-track/',
      ),
    );

    expect(
      order.locationPrecisionAt(config),
      OrderLocationPrecision.approximate,
    );
  });

  test('uses precise location for ASAP and PROCESS orders', () {
    const config = MobileOrderLocationConfig(
      enabled: true,
      roomType: 'order_location',
      approximateRadiusMeters: 1000,
      preStartIntervalSeconds: 300,
      preciseBeforeStartSeconds: 900,
      preciseIntervalSeconds: 10,
      distanceFilterMeters: 15,
      track: MobileOrderLocationTrackConfig(
        enabled: false,
        uploadIntervalSeconds: 300,
        minPointIntervalSeconds: 10,
        maxFileSizeMb: 10,
        endpointTemplate:
            '/dbsynce/api/v1/mobile/orders/{order_id}/provider-track/',
      ),
    );
    final asap = OrderModel.fromJson({
      'id': 46,
      'status_code': 'PRE_START',
      'asap': true,
      'service': {'id': 11, 'name': 'Поездка'},
      'location_type': '1',
    });
    final process = OrderModel.fromJson({
      'id': 47,
      'status_code': 'PROCESS',
      'service': {'id': 11, 'name': 'Поездка'},
      'location_type': '1',
    });

    expect(asap.locationPrecisionAt(config), OrderLocationPrecision.precise);
    expect(process.locationPrecisionAt(config), OrderLocationPrecision.precise);
  });

  test('accepts live location only from the matching order participant', () {
    final order = OrderModel.fromJson({
      'id': 46,
      'status_code': 'PROCESS',
      'service': {'id': 11, 'name': 'Поездка'},
      'provider': {
        'user': {'id': 3, 'username': 'provider-3'},
      },
    });
    final valid = LiveOrderLocation(
      orderId: 46,
      party: OrderLocationParty.provider,
      precision: OrderLocationPrecision.precise,
      latitude: 55.75,
      longitude: 37.61,
      recordedAt: DateTime.now(),
      expiresAt: DateTime.now().add(const Duration(minutes: 1)),
      eventId: 'event-1',
      senderUserId: 3,
      senderUid: 'provider-3',
    );
    final foreign = LiveOrderLocation(
      orderId: 46,
      party: OrderLocationParty.provider,
      precision: OrderLocationPrecision.precise,
      latitude: 55.75,
      longitude: 37.61,
      recordedAt: DateTime.now(),
      expiresAt: DateTime.now().add(const Duration(minutes: 1)),
      eventId: 'event-2',
      senderUserId: 9,
      senderUid: 'provider-9',
    );

    expect(order.acceptsLiveLocation(valid), isTrue);
    expect(order.acceptsLiveLocation(foreign), isFalse);
  });
  test('parses quantity-aware tariff and order quantity', () {
    final order = OrderModel.fromJson({
      'id': 88,
      'status_code': 'BOOKED',
      'quantity': '3.250',
      'service': {
        'id': 11,
        'name': 'Штучный тариф',
        'effective_price_type': '3',
        'uses_quantity': true,
        'pricing_label': '500 ₽ / единица',
      },
    });

    expect(order.service.usesQuantity, isTrue);
    expect(order.service.effectivePriceType, '3');
    expect(order.quantity, '3.250');
  });

  test('parses tariff duration contract and historical order duration', () {
    final order = OrderModel.fromJson({
      'id': 89,
      'status_code': 'BOOKED',
      'requested_duration_value': '2.00',
      'requested_duration_unit': 'months',
      'service': {
        'id': 11,
        'name': 'Календарный тариф',
        'order_duration': {
          'unit': 'months',
          'unit_label': 'месяцы',
          'required': true,
          'calendar': true,
        },
      },
    });

    expect(order.service.orderDuration?.unit, 'months');
    expect(order.service.orderDuration?.calendar, isTrue);
    expect(order.requestedDurationValue, '2.00');
    expect(order.requestedDurationUnit, 'months');
    expect(order.hasRequestedDuration, isTrue);
  });

  test('serializes requested duration separately from quantity and finish', () {
    const draft = CreateOrderDraft(
      serviceId: 11,
      title: 'Длительный заказ',
      addressStart: 'Адрес начала',
      addressFinish: 'Адрес завершения',
      quantity: '3',
      requestedDurationValue: '2',
      requestedDurationUnit: 'months',
    );

    final payload = draft.toJson();
    expect(payload['quantity'], '3');
    expect(payload['requested_duration_value'], '2');
    expect(payload['requested_duration_unit'], 'months');
    expect(payload.containsKey('time_finish_placed'), isFalse);
  });

  test('serializes explicit quantity in create draft', () {
    const draft = CreateOrderDraft(
      serviceId: 11,
      title: 'Три единицы',
      addressStart: 'Адрес начала',
      addressFinish: 'Адрес завершения',
      quantity: '3.125',
    );

    expect(draft.toJson()['quantity'], '3.125');
  });

  test('parses participant-visible execution related entities', () {
    final snapshot = OrderExecutionSnapshot.fromJson({
      'configured': true,
      'available': true,
      'initialized': true,
      'mode': 'DYNAMIC',
      'workspace_public_id': 'workspace-1',
      'policy': const {},
      'stages': const [],
      'completion_gate': {'allowed': true},
      'timeline': const [],
      'related': {
        'artifacts': [
          {
            'public_id': 'artifact-1',
            'title': 'Чек',
            'type_code': 'EXPENSE_PROOF',
            'owner_side': 'PROVIDER',
            'filename': 'proof.pdf',
            'media_type': 'application/pdf',
            'download_available': true,
            'api_download_url':
                '/webservice/api/v1/orders/1/artifacts/a/download/',
          },
        ],
        'correspondence': [
          {
            'public_id': 'corr-1',
            'subject': 'Ответ',
            'body': 'Текст ответа',
            'direction': 'INCOMING',
            'channel_code': 'EMAIL',
            'status_code': 'DELIVERED',
            'attachments': const [],
          },
        ],
        'additional_costs': [
          {
            'public_id': 'cost-1',
            'kind': 'PURCHASE',
            'amount': '250.00',
            'currency': 'RUB',
            'compensation_status': 'CONFIRMED',
            'compensation_reference': 'purchase-1',
            'evidence': const [],
          },
        ],
      },
    });

    expect(snapshot.related.artifacts.single.title, 'Чек');
    expect(snapshot.related.correspondence.single.body, 'Текст ответа');
    expect(snapshot.related.additionalCosts.single.amount, '250.00');
  });

  test(
    'parses selectable provider requirements and sends only selected ids',
    () {
      final options = OrderCreationOptions.fromJson({
        'contexts': {
          'personal': {'available': true},
          'corporate': {'enabled': false, 'clients': const []},
        },
        'selected': const {},
        'categories': const [],
        'services': const [],
        'providers': const [],
        'provider_requirements': const [
          {
            'public_id': '11111111-1111-1111-1111-111111111111',
            'title': 'Дополнительная проверка',
            'level': 'C',
            'origin': 'category',
          },
        ],
        'errors': const [],
      });
      const draft = CreateOrderDraft(
        serviceId: 11,
        title: 'Заказ',
        addressStart: 'Старт',
        addressFinish: 'Финиш',
        providerRequirementIds: ['11111111-1111-1111-1111-111111111111'],
      );

      expect(
        options.providerRequirements.single.title,
        'Дополнительная проверка',
      );
      expect(draft.toJson()['provider_requirements'], [
        '11111111-1111-1111-1111-111111111111',
      ]);
    },
  );

  test(
    'parses effective and order-local provider requirements from detail',
    () {
      final order = OrderModel.fromJson({
        'id': 91,
        'status_code': 'BOOKED',
        'service': {'id': 11, 'name': 'Услуга'},
        'provider_requirements': {
          'inherited': const [
            {
              'public_id': 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa',
              'title': 'Базовая проверка',
              'level': 'P',
              'origin': 'category',
              'satisfied': true,
            },
          ],
          'effective': const [
            {
              'public_id': 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa',
              'title': 'Базовая проверка',
              'level': 'P',
              'origin': 'category',
              'satisfied': true,
            },
            {
              'public_id': 'bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb',
              'title': 'Проверка Заказа',
              'level': 'C',
              'origin': 'order',
              'satisfied': false,
            },
          ],
          'delta': const [
            {
              'public_id': 'bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb',
              'title': 'Проверка Заказа',
              'level': 'C',
              'origin': 'order',
              'satisfied': false,
            },
          ],
        },
      });

      expect(order.providerRequirementsInherited, hasLength(1));
      expect(
        order.providerRequirementsInherited.single.title,
        'Базовая проверка',
      );
      expect(order.providerRequirementsEffective, hasLength(2));
      expect(order.providerRequirementsEffective.first.satisfied, isTrue);
      expect(order.providerRequirementsDelta.single.isOrderDelta, isTrue);
      expect(order.providerRequirementsDelta.single.satisfied, isFalse);
    },
  );
}
