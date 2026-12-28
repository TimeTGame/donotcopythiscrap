import 'dart:async';

import 'package:dio/dio.dart';
import 'package:sharix_mobile/src/config/build_profile.dart';
import 'package:sharix_mobile/src/core/network/mock_work_api.dart';

const _fallbackManifestLightTheme = <String, String>{
  '--primary': '#318ce7',
  '--secondary': '#717989',
  '--success': '#03c03c',
  '--warning': '#f9cb35',
  '--danger': '#eb2020',
  '--info': '#9747ff',
  '--bs-body-bg': '#ffffff',
  '--text-color': '#212529',
  '--text-muted-color': '#555e71',
  '--nav-bg-color': '#ffffff',
  '--strip': '#ddecfb',
  '--bs-border-color': '#d8d8d8',
  '--btn-txt-color': '#ffffff',
};

const _fallbackManifestDarkTheme = <String, String>{
  '--primary': '#5aa8ff',
  '--secondary': '#8d95a3',
  '--success': '#14d56d',
  '--warning': '#ffd65a',
  '--danger': '#ff6c6c',
  '--info': '#b68aff',
  '--bs-body-bg': '#3f3f3f',
  '--text-color': '#d9dbdd',
  '--text-muted-color': '#7c8696',
  '--nav-bg-color': '#070606',
  '--strip': '#1c1f26',
  '--bs-border-color': '#33373e',
  '--btn-txt-color': '#0b0e12',
};

class MockApiInterceptor extends Interceptor {
  MockApiInterceptor(this.profile);

  final BuildProfile profile;
  final _workApi = MockWorkApi();
  final Map<int, Map<String, dynamic>> _orders = _seedOrders();
  bool _available = true;
  int _providerGap = 0;
  String _demoLogin = 'demo';
  bool _demoPersonalClientProfile = true;
  int _nextResourceId = 503;
  int _nextFrequentAddressId = 3;
  int _nextPreferenceId = 3;
  List<int>? _demoAvatar;
  final List<Map<String, dynamic>> _demoFrequentAddresses = [
    {
      'id': 1,
      'title': 'Дом',
      'address': 'Москва, Тверская улица, 1',
      'location': {'latitude': 55.757123, 'longitude': 37.615456},
    },
    {
      'id': 2,
      'title': 'Работа',
      'address': 'Москва, Красная площадь, 1',
      'location': {'latitude': 55.753930, 'longitude': 37.620795},
    },
  ];
  final List<Map<String, dynamic>> _demoPreferredProviders = [
    {'id': 1, 'service_id': 11, 'provider_id': 20, 'position': 1},
    {'id': 2, 'service_id': 11, 'provider_id': 22, 'position': 2},
  ];
  final List<Map<String, dynamic>> _demoResources = [
    {
      'id': 501,
      'title': 'Автомобиль №501',
      'resource_type': '00000',
      'resource_type_title': 'Автомобиль — Нулевой класс',
      'location_type': '1',
      'location_type_title': 'dynamic',
      'location_type_locked': true,
      'status': '0',
      'status_title': 'active',
      'company': {'id': 31, 'title': 'Демо-партнер'},
      'owner': {'id': 1, 'title': 'Демо пользователь'},
      'access_label': 'Мой ресурс',
      'is_owned': true,
      'can_edit': true,
      'address': 'Москва, Красная площадь',
      'location': {'latitude': 55.751244, 'longitude': 37.618423},
    },
  ];

  final List<Map<String, dynamic>> _demoCards = [
    {
      'id': '1',
      'label': '•••• 4242',
      'caption': 'Основная карта',
      'expiry_date': '12/29',
      'is_default': true,
      'active': true,
      'ready': true,
    },
  ];

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    Future<void>.delayed(const Duration(milliseconds: 180), () async {
      final path = options.uri.path;
      final method = options.method.toUpperCase();
      Object? body;
      int status = 200;

      if (_workApi.response(options) case (final workStatus, final workBody)) {
        status = workStatus;
        body = workBody;
      } else if (path.endsWith('/register/') && method == 'POST') {
        final data =
            (options.data as Map?)?.cast<String, dynamic>() ??
            const <String, dynamic>{};
        final phone = data['phone_number']?.toString() ?? '79990000000';
        body = {
          'id': phone,
          'username': phone,
          'phone_number': phone,
          'email': data['email']?.toString() ?? 'demo@example.org',
          'registration_role': 'client',
        };
        status = 201;
      } else if (path.endsWith('/login/')) {
        final data =
            (options.data as Map?)?.cast<String, dynamic>() ??
            const <String, dynamic>{};
        _demoLogin =
            (data['username'] ??
                    data['phone_number'] ??
                    data['login'] ??
                    'demo')
                .toString();
        body = {
          'auth_token': 'demo-token',
          'token': 'demo-token',
          'user_id': 1,
        };
      } else if (path.endsWith('/logout/')) {
        body = {'detail': 'ok'};
      } else if (path.endsWith('/mobile/manifest/')) {
        body = _manifest();
      } else if (path.endsWith('/mobile/bootstrap/')) {
        body = _bootstrap();
      } else if (path.endsWith('/mobile/customer/personal-client/')) {
        if (method == 'POST') _demoPersonalClientProfile = true;
        body = {
          'schema_version': 1,
          'success': true,
          'message': 'Личный профиль клиента создан.',
          'client': _demoClientContext(),
        };
      } else if (path.endsWith(
        '/mobile/customer-settings/frequent-addresses/',
      )) {
        if (method == 'POST') {
          final data =
              (options.data as Map?)?.cast<String, dynamic>() ?? const {};
          final item = <String, dynamic>{
            'id': _nextFrequentAddressId++,
            'title': data['title']?.toString() ?? '',
            'address': data['address']?.toString() ?? '',
            'location': Map<String, dynamic>.from(
              (data['location'] as Map?) ?? const {},
            ),
          };
          _demoFrequentAddresses.add(item);
          body = {'schema_version': 1, 'enabled': true, 'item': item};
          status = 201;
        } else {
          body = {
            'schema_version': 1,
            'enabled': true,
            'items': _demoFrequentAddresses,
          };
        }
      } else if (RegExp(
        r'/mobile/customer-settings/frequent-addresses/\d+/$',
      ).hasMatch(path)) {
        final id = int.parse(
          RegExp(
            r'/mobile/customer-settings/frequent-addresses/(\d+)/$',
          ).firstMatch(path)!.group(1)!,
        );
        final index = _demoFrequentAddresses.indexWhere(
          (item) => item['id'] == id,
        );
        if (index < 0) {
          body = {'detail': 'Частый адрес не найден.', 'code': 'not_found'};
          status = 404;
        } else if (method == 'DELETE') {
          _demoFrequentAddresses.removeAt(index);
          body = null;
          status = 204;
        } else {
          final item = _demoFrequentAddresses[index];
          if (method == 'PATCH') {
            final data =
                (options.data as Map?)?.cast<String, dynamic>() ?? const {};
            if (data.containsKey('title')) item['title'] = data['title'];
            if (data.containsKey('address')) item['address'] = data['address'];
            if (data.containsKey('location')) {
              item['location'] = Map<String, dynamic>.from(
                (data['location'] as Map?) ?? const {},
              );
            }
          }
          body = {'schema_version': 1, 'enabled': true, 'item': item};
        }
      } else if (path.endsWith(
        '/mobile/customer-settings/preferred-providers/reorder/',
      )) {
        final data =
            (options.data as Map?)?.cast<String, dynamic>() ?? const {};
        final serviceId = int.tryParse(data['service_id']?.toString() ?? '');
        final ids =
            [
              for (final value in (data['preference_ids'] as List? ?? const []))
                int.tryParse(value.toString()),
            ].whereType<int>().toList();
        for (var index = 0; index < ids.length; index++) {
          final preference = _demoPreferredProviders.firstWhere(
            (item) => item['id'] == ids[index],
          );
          preference['position'] = index + 1;
        }
        body = _preferredProvidersPayload(serviceId);
      } else if (path.endsWith(
        '/mobile/customer-settings/preferred-providers/',
      )) {
        final serviceId = int.tryParse(
          options.queryParameters['service_id']?.toString() ?? '',
        );
        if (method == 'POST') {
          final data =
              (options.data as Map?)?.cast<String, dynamic>() ?? const {};
          final selectedServiceId = int.parse(data['service_id'].toString());
          final providerId = int.parse(data['provider_id'].toString());
          final sameService = _demoPreferredProviders.where(
            (item) => item['service_id'] == selectedServiceId,
          );
          final preference = <String, dynamic>{
            'id': _nextPreferenceId++,
            'service_id': selectedServiceId,
            'provider_id': providerId,
            'position': sameService.length + 1,
          };
          _demoPreferredProviders.add(preference);
          body = {
            'schema_version': 1,
            'enabled': true,
            'item': _preferredProviderItem(preference),
          };
          status = 201;
        } else {
          body = _preferredProvidersPayload(serviceId);
        }
      } else if (RegExp(
        r'/mobile/customer-settings/preferred-providers/\d+/$',
      ).hasMatch(path)) {
        final id = int.parse(
          RegExp(
            r'/mobile/customer-settings/preferred-providers/(\d+)/$',
          ).firstMatch(path)!.group(1)!,
        );
        final index = _demoPreferredProviders.indexWhere(
          (item) => item['id'] == id,
        );
        if (index < 0) {
          body = {
            'detail': 'Предпочтительный исполнитель не найден.',
            'code': 'not_found',
          };
          status = 404;
        } else {
          final serviceId = _demoPreferredProviders[index]['service_id'];
          _demoPreferredProviders.removeAt(index);
          final remaining =
              _demoPreferredProviders
                  .where((item) => item['service_id'] == serviceId)
                  .toList()
                ..sort(
                  (left, right) => (left['position'] as int).compareTo(
                    right['position'] as int,
                  ),
                );
          for (var position = 0; position < remaining.length; position++) {
            remaining[position]['position'] = position + 1;
          }
          body = null;
          status = 204;
        }
      } else if (path.endsWith('/mobile/installations/')) {
        body = {'registered': method != 'DELETE'};
        status = method == 'POST' ? 201 : 200;
      } else if (path.endsWith('/mobile/profile/avatar/')) {
        if (method == 'GET') {
          body = _demoAvatar;
          status = _demoAvatar == null ? 204 : 200;
        } else if (method == 'DELETE') {
          _demoAvatar = null;
          body = {'success': true, 'available': false};
        } else if (method == 'POST' && options.data is FormData) {
          final form = options.data as FormData;
          MultipartFile? avatar;
          for (final entry in form.files) {
            if (entry.key == 'avatar') {
              avatar = entry.value;
              break;
            }
          }
          final selectedAvatar = avatar;
          if (selectedAvatar == null) {
            body = {'detail': 'Avatar file is missing'};
            status = 400;
          } else {
            _demoAvatar = await selectedAvatar.finalize().fold<List<int>>(
              <int>[],
              (bytes, chunk) => bytes..addAll(chunk),
            );
            body = {
              'success': true,
              'available': true,
              'content_type': 'image/jpeg',
              'size_bytes': _demoAvatar!.length,
            };
          }
        } else {
          body = {'detail': 'Unsupported avatar operation'};
          status = 405;
        }
      } else if (path.endsWith('/mobile/support/conversations/')) {
        body = {
          'schema_version': 1,
          'available': true,
          'reason': '',
          'xmpp': {
            'domain': profile.xmpp.domain,
            'muc_service': profile.xmpp.mucDomain,
            'jid': '$_demoLogin@${profile.xmpp.domain}',
            'history': 'mam',
          },
          'rooms': [
            {
              'id': 'room:order_demo_42_support@${profile.xmpp.mucDomain}',
              'kind': 'room',
              'jid': 'order_demo_42_support@${profile.xmpp.mucDomain}',
              'name': 'order_demo_42_support',
              'title': 'Заказ №42 — клиент, получатель и поддержка',
              'source': 'order',
              'conversation_type': 'support',
              'business_id': 42,
              'can_send': true,
            },
            {
              'id': 'room:ticket_17_type_320@${profile.xmpp.mucDomain}',
              'kind': 'room',
              'jid': 'ticket_17_type_320@${profile.xmpp.mucDomain}',
              'name': 'ticket_17_type_320',
              'title': 'Поддержка по тикету №17',
              'source': 'ticket',
              'conversation_type': 'ticket',
              'business_id': 17,
              'can_send': true,
            },
          ],
          'order_channels': [
            {
              'id': 'room:order_demo_42_support@${profile.xmpp.mucDomain}',
              'kind': 'room',
              'jid': 'order_demo_42_support@${profile.xmpp.mucDomain}',
              'name': 'order_demo_42_support',
              'title': 'Клиент, получатель и поддержка',
              'source': 'order',
              'conversation_type': 'support',
              'business_id': 42,
              'can_send': true,
            },
            {
              'id':
                  'auxiliary:order_demo_42_order_location@${profile.xmpp.mucDomain}',
              'kind': 'auxiliary',
              'jid': 'order_demo_42_order_location@${profile.xmpp.mucDomain}',
              'name': 'order_demo_42_order_location',
              'title': 'Геопозиция заказа',
              'source': 'order',
              'conversation_type': 'order_location',
              'business_id': 42,
              'can_send': false,
            },
            {
              'id': 'auxiliary:order_demo_42_events@${profile.xmpp.mucDomain}',
              'kind': 'auxiliary',
              'jid': 'order_demo_42_events@${profile.xmpp.mucDomain}',
              'name': 'order_demo_42_events',
              'title': 'События заказа',
              'source': 'order',
              'conversation_type': 'events',
              'business_id': 42,
              'can_send': false,
            },
          ],
          'conversations': [
            {
              'id': 'direct:2101@${profile.xmpp.domain}',
              'kind': 'direct',
              'jid': '2101@${profile.xmpp.domain}',
              'name': '2101',
              'title': 'Поддержка',
              'source': 'support',
              'conversation_type': 'direct',
              'business_id': null,
              'can_send': true,
            },
          ],
          'warnings': const [],
        };
      } else if (path.endsWith('/mobile/resources/create-schema/')) {
        final type = options.queryParameters['resource_type']?.toString() ?? '';
        body = {
          'schema_version': 1,
          'available': true,
          'reason': '',
          'base': {
            'companies': [
              {'id': 31, 'title': 'Демо-партнер'},
            ],
            'resource_types': [
              {'code': '00000', 'title': 'Автомобиль — Нулевой класс'},
              {'code': '00100', 'title': 'Автомобиль — Эконом'},
              {'code': '10004', 'title': 'Помещение — Нулевой класс'},
            ],
            'selected': {
              'company_id': 31,
              'resource_type': type.isEmpty ? null : type,
            },
          },
          'extension':
              type.isEmpty
                  ? {'enabled': false, 'sections': []}
                  : {
                    'enabled': true,
                    'sections': [
                      {
                        'code': 'demo.resource',
                        'title': 'Дополнительные данные',
                        'description': 'Демонстрационная схема ресурса.',
                        'fields': [
                          {
                            'key': 'address',
                            'label': 'Адрес',
                            'type': 'string',
                            'required': true,
                            'read_only': false,
                            'choices': [],
                          },
                          {
                            'key': 'latitude',
                            'label': 'Широта',
                            'type': 'number',
                            'required': false,
                            'read_only': false,
                            'choices': [],
                          },
                          {
                            'key': 'longitude',
                            'label': 'Долгота',
                            'type': 'number',
                            'required': false,
                            'read_only': false,
                            'choices': [],
                          },
                          {
                            'key': 'description',
                            'label': 'Описание',
                            'type': 'text',
                            'required': false,
                            'read_only': false,
                            'choices': [],
                          },
                        ],
                        'groups': [],
                      },
                    ],
                  },
        };
      } else if (RegExp(r'/mobile/resources/\d+/$').hasMatch(path)) {
        final id = int.parse(
          RegExp(r'/mobile/resources/(\d+)/$').firstMatch(path)!.group(1)!,
        );
        final resource = _demoResources.firstWhere((item) => item['id'] == id);
        if (method == 'PATCH') {
          final data =
              (options.data as Map?)?.cast<String, dynamic>() ?? const {};
          resource['resource_type'] =
              data['resource_type'] ?? resource['resource_type'];
          resource['status'] = '1';
          resource['status_title'] = 'deactivated';
        }
        final extensionValues = {
          'enabled': true,
          'sections': [
            {
              'code': 'demo.resource',
              'title': 'Дополнительные данные',
              'values': {
                'address': resource['address'],
                'latitude': (resource['location'] as Map?)?['latitude'],
                'longitude': (resource['location'] as Map?)?['longitude'],
                'description': 'Демонстрационный ресурс',
              },
            },
          ],
        };
        final detail = Map<String, dynamic>.from(resource)
          ..['extension'] = {
            'schema': {
              'enabled': true,
              'sections': [
                {
                  'code': 'demo.resource',
                  'title': 'Дополнительные данные',
                  'fields': [
                    {
                      'key': 'address',
                      'label': 'Адрес',
                      'type': 'string',
                      'required': true,
                      'read_only': false,
                      'choices': [],
                    },
                    {
                      'key': 'latitude',
                      'label': 'Широта',
                      'type': 'number',
                      'required': false,
                      'read_only': false,
                      'choices': [],
                    },
                    {
                      'key': 'longitude',
                      'label': 'Долгота',
                      'type': 'number',
                      'required': false,
                      'read_only': false,
                      'choices': [],
                    },
                    {
                      'key': 'description',
                      'label': 'Описание',
                      'type': 'text',
                      'required': false,
                      'read_only': false,
                      'choices': [],
                    },
                  ],
                },
              ],
            },
            'values': extensionValues,
          };
        body =
            method == 'PATCH'
                ? {
                  'schema_version': 1,
                  'success': true,
                  'message': 'Изменения отправлены на повторную проверку.',
                  'resource': detail,
                }
                : {'schema_version': 1, 'resource': detail};
      } else if (path.endsWith('/mobile/resources/')) {
        if (method == 'POST') {
          final data =
              (options.data as Map?)?.cast<String, dynamic>() ?? const {};
          final Map<String, dynamic> resource = {
            'id': _nextResourceId++,
            'title': 'Новый ресурс',
            'resource_type': data['resource_type'] ?? '00000',
            'resource_type_title': 'Ресурс',
            'status': '1',
            'status_title': 'deactivated',
            'company': {
              'id': data['company_id'] ?? 31,
              'title': 'Демо-партнер',
            },
            'owner': {'id': 1, 'title': 'Демо пользователь'},
            'access_label': 'Мой ресурс',
            'is_owned': true,
            'can_edit': true,
            'address': '',
            'location': null,
          };
          _demoResources.insert(0, resource);
          body = {
            'schema_version': 1,
            'success': true,
            'message': 'Ресурс создан и отправлен на проверку.',
            'resource': resource,
          };
          status = 201;
        } else {
          body = {
            'schema_version': 1,
            'available': true,
            'can_create': true,
            'reason': '',
            'owned': _demoResources,
            'shared': const [],
          };
        }
      } else if (path.endsWith('/mobile/map/objects/')) {
        body = {
          'schema_version': 1,
          'summary': {'offer_count': 1, 'resource_count': 1, 'group_count': 1},
          'groups': [
            {
              'id': '55.751244,37.618423',
              'location': {'latitude': 55.751244, 'longitude': 37.618423},
              'object_count': 2,
              'kinds': ['offer', 'resource'],
              'objects': [
                {
                  'id': 'offer:20',
                  'kind': 'offer',
                  'marker_kind': 'offer',
                  'title': 'Поездка с водителем',
                  'subtitle': 'Алексей Петров',
                  'description': 'Демонстрационное предложение исполнителя.',
                  'address': 'Москва, Красная площадь',
                  'location': {'latitude': 55.751244, 'longitude': 37.618423},
                  'order_options': [
                    {
                      'title': 'Поездка с водителем',
                      'prefill': {
                        'provider_id': 20,
                        'service_id': 11,
                        'service_category_id': 1,
                        'resource_id': 501,
                        'address_start': 'Москва, Красная площадь',
                        'location_start': {
                          'latitude': 55.751244,
                          'longitude': 37.618423,
                        },
                        'address_finish_predicted': 'Москва, Тверская улица, 1',
                        'location_finish_predicted': {
                          'latitude': 55.7576,
                          'longitude': 37.6137,
                        },
                      },
                    },
                  ],
                  'actions': {
                    'create_order': {'available': true},
                    'create_offer': {
                      'available': true,
                      'prefill': {
                        'service_id': 11,
                        'address': 'Москва, Красная площадь',
                        'location': {
                          'latitude': 55.751244,
                          'longitude': 37.618423,
                        },
                      },
                    },
                  },
                },
                {
                  'id': 'resource:501',
                  'kind': 'resource',
                  'marker_kind': 'resource',
                  'title': 'Автомобиль №501',
                  'subtitle': 'Демо-партнер',
                  'description': '',
                  'address': 'Москва, Красная площадь',
                  'location': {'latitude': 55.751244, 'longitude': 37.618423},
                  'order_options': [
                    {
                      'title': 'Поездка с водителем',
                      'subtitle': 'Алексей Петров',
                      'prefill': {
                        'provider_id': 20,
                        'service_id': 11,
                        'service_category_id': 1,
                        'resource_id': 501,
                        'address_start': 'Москва, Красная площадь',
                        'location_start': {
                          'latitude': 55.751244,
                          'longitude': 37.618423,
                        },
                        'address_finish_predicted': 'Москва, Тверская улица, 1',
                        'location_finish_predicted': {
                          'latitude': 55.7576,
                          'longitude': 37.6137,
                        },
                      },
                    },
                  ],
                  'actions': {
                    'create_order': {'available': true},
                    'create_offer': {
                      'available': true,
                      'prefill': {
                        'service_id': 11,
                        'resource_id': 501,
                        'address': 'Москва, Красная площадь',
                        'location': {
                          'latitude': 55.751244,
                          'longitude': 37.618423,
                        },
                      },
                    },
                  },
                },
              ],
            },
          ],
        };
      } else if (path.endsWith('/mobile/locations/search/')) {
        final query = options.queryParameters['q']?.toString().trim() ?? '';
        body = {
          'schema_version': 1,
          'results':
              query.length < 3
                  ? const []
                  : [
                    {
                      'label': '$query, Москва, Россия',
                      'location': {
                        'latitude': 55.751244,
                        'longitude': 37.618423,
                      },
                    },
                    {
                      'label': '$query, Московская область, Россия',
                      'location': {
                        'latitude': 55.780000,
                        'longitude': 37.590000,
                      },
                    },
                  ],
        };
      } else if (path.endsWith('/mobile/locations/reverse/')) {
        final latitude =
            double.tryParse(
              options.queryParameters['latitude']?.toString() ?? '',
            ) ??
            55.751244;
        final longitude =
            double.tryParse(
              options.queryParameters['longitude']?.toString() ?? '',
            ) ??
            37.618423;
        body = {
          'schema_version': 1,
          'result': {
            'label':
                'Выбранная точка ${latitude.toStringAsFixed(6)}, ${longitude.toStringAsFixed(6)}',
            'location': {'latitude': latitude, 'longitude': longitude},
          },
        };
      } else if (path.endsWith('/mobile/catalog/')) {
        body = {
          'schema_version': 1,
          'categories': [
            {
              'id': 1,
              'code': 'assist',
              'title': 'Сопровождение и поездки',
              'description': 'Услуги сопровождения и поездок по городу.',
              'image_url': '',
              'service_count': 2,
              'order': {'category_id': 1, 'payment_required': true},
              'pricing': {'visible': true, 'type_label': 'За услугу'},
              'legal_documents': _demoLegalDocuments('category', 1),
            },
          ],
        };
      } else if (RegExp(r'/mobile/catalog/categories/\d+/$').hasMatch(path)) {
        body = {
          'schema_version': 1,
          'category': {
            'id': 1,
            'code': 'assist',
            'title': 'Сопровождение и поездки',
            'description': 'Услуги сопровождения и поездок по городу.',
            'image_url': '',
            'service_count': 2,
            'order': {'category_id': 1, 'payment_required': true},
            'pricing': {'visible': true, 'type_label': 'За услугу'},
            'legal_documents': _demoLegalDocuments('category', 1),
          },
          'services': [_demoService(11), _demoService(12)],
        };
      } else if (RegExp(r'/mobile/catalog/services/\d+/$').hasMatch(path)) {
        final id = int.parse(
          RegExp(r'/services/(\d+)/').firstMatch(path)!.group(1)!,
        );
        body = {'schema_version': 1, 'service': _demoService(id)};
      } else if (path.endsWith('/mobile/orders/options/')) {
        final corpId = int.tryParse(
          options.queryParameters['corp_client_id']?.toString() ?? '',
        );
        final serviceId = int.tryParse(
          options.queryParameters['service_id']?.toString() ?? '',
        );
        final providerId = int.tryParse(
          options.queryParameters['provider_id']?.toString() ?? '',
        );
        final resourceId = int.tryParse(
          options.queryParameters['resource_id']?.toString() ?? '',
        );
        final providers = <Map<String, dynamic>>[
          for (final provider in _customerSettingsProviders)
            if (serviceId != null && provider['service_id'] == serviceId)
              {
                'id': provider['id'],
                'title': provider['title'],
                'service_id': provider['service_id'],
                'resource_id': provider['id'] == 20 ? 501 : null,
                'is_preferred':
                    _preferencePosition(serviceId, provider['id'] as int) !=
                    null,
                'preference_position': _preferencePosition(
                  serviceId,
                  provider['id'] as int,
                ),
              },
        ];
        providers.sort((left, right) {
          final leftPosition = left['preference_position'] as int?;
          final rightPosition = right['preference_position'] as int?;
          if (leftPosition != null && rightPosition == null) return -1;
          if (leftPosition == null && rightPosition != null) return 1;
          if (leftPosition != null && rightPosition != null) {
            return leftPosition.compareTo(rightPosition);
          }
          return 0;
        });
        body = {
          'schema_version': 1,
          'contexts': {
            'personal': _demoClientContext(),
            'corporate': {
              'enabled': true,
              'clients': [
                {'id': 301, 'title': 'ООО Демо'},
              ],
            },
          },
          'selected': {
            'corp_client_id': corpId,
            'service_category_id': serviceId == null ? null : 1,
            'service_id': serviceId,
            'provider_id': providerId,
            'resource_id': resourceId,
          },
          'categories': [
            {'id': 1, 'title': 'Сопровождение и поездки'},
          ],
          'services': [_demoService(11), _demoService(12)],
          'providers': providers,
          'errors': [
            if (resourceId != null && providerId == null)
              {
                'field': 'resource_id',
                'message': 'Для проверки ресурса необходимо выбрать Provider.',
              },
            if (resourceId != null &&
                providerId != null &&
                !(providerId == 20 && resourceId == 501))
              {
                'field': 'resource_id',
                'message':
                    'Выбранный Provider не относится к указанному ресурсу.',
              },
          ],
        };
      } else if (path.endsWith('/services/')) {
        body = {
          'results': [
            {
              'id': 11,
              'name': 'Поездка с водителем',
              'description': 'Заказ поездки по указанному адресу',
              'price': '1200.00',
              'service_category': 1,
            },
            {
              'id': 12,
              'name': 'Сопровождение',
              'description': 'Сопровождение клиента исполнителем',
              'price': '900.00',
              'service_category': 1,
            },
          ],
          'next': null,
          'previous': null,
        };
      } else if (path.endsWith('/service-categories/')) {
        body = {
          'results': [
            {
              'id': 1,
              'title': 'Assist',
              'description': 'Услуги сопровождения и поездок',
            },
          ],
          'next': null,
          'previous': null,
        };
      } else if (path.endsWith('/orders/options/')) {
        body = {
          'service_categories': [
            {'id': 1, 'title': 'Assist'},
          ],
          'services': [
            {'id': 11, 'name': 'Поездка с водителем', 'price': '1200.00'},
            {'id': 12, 'name': 'Сопровождение', 'price': '900.00'},
          ],
          'providers': [
            {'id': 20, 'display_name': 'Алексей Петров', 'rating': 4.9},
          ],
        };
      } else if (path.endsWith('/mobile/payments/config/')) {
        body = {
          'schema_version': 1,
          'enabled': true,
          'mode': 'service',
          'mode_label': 'Платёж принимает Сервис',
          'message': 'Платежи и привязки карт обрабатываются Сервисом.',
          'currency': {'code': 'RUB', 'symbol': '₽'},
          'personal': {
            ..._demoClientContext(),
            'cards_enabled':
                profile.application.topology.supportsCustomer &&
                _demoPersonalClientProfile,
            'web_url': '${profile.backend.baseUrl}/my/payments/client/',
          },
          'corporate': {
            'available': profile.application.topology.supportsCustomer,
            'clients': [
              {'id': 301, 'title': 'ООО Демо'},
            ],
            'web_url': '${profile.backend.baseUrl}/my/payments/client/',
            'message':
                'Настройка платежей организаций выполняется в личном кабинете Сервиса.',
          },
          'provider': {
            'earnings_enabled': profile.application.topology.supportsProvider,
            'web_url': '${profile.backend.baseUrl}/my/payments/provider/',
          },
        };
      } else if (path.endsWith('/mobile/payments/cards/refresh/')) {
        body = {
          'success': true,
          'message': 'Список карт обновлен.',
          'form_url': '',
        };
      } else if (RegExp(
        r'/mobile/payments/cards/[^/]+/default/$',
      ).hasMatch(path)) {
        final id =
            RegExp(
              r'/mobile/payments/cards/([^/]+)/default/$',
            ).firstMatch(path)!.group(1)!;
        for (final card in _demoCards) {
          card['is_default'] = card['id'] == id;
        }
        body = {
          'success': true,
          'message': 'Основная карта обновлена.',
          'form_url': '',
        };
      } else if (RegExp(r'/mobile/payments/cards/[^/]+/$').hasMatch(path) &&
          method == 'DELETE') {
        final id =
            RegExp(
              r'/mobile/payments/cards/([^/]+)/$',
            ).firstMatch(path)!.group(1)!;
        _demoCards.removeWhere((card) => card['id'] == id);
        if (_demoCards.isNotEmpty &&
            !_demoCards.any((card) => card['is_default'] == true)) {
          _demoCards.first['is_default'] = true;
        }
        body = {'success': true, 'message': 'Карта удалена.', 'form_url': ''};
      } else if (path.endsWith('/mobile/payments/cards/')) {
        if (method == 'POST') {
          body = {
            'success': true,
            'message': 'Открыта демонстрационная платежная форма.',
            'form_url': 'https://example.org/demo-card-binding',
          };
        } else {
          body = {
            'schema_version': 1,
            'enabled': true,
            'mode': 'service',
            'message': '',
            'cards': _demoCards,
          };
        }
      } else if (path.endsWith('/mobile/provider/earnings/')) {
        body = {
          'schema_version': 1,
          'enabled': true,
          'mode': 'service',
          'message': '',
          'currency': {'code': 'RUB', 'symbol': '₽'},
          'positions': [
            {'id': '20', 'title': 'Поездка с водителем — Демо-партнер'},
            {'id': '21', 'title': 'Сопровождение — Демо-партнер'},
          ],
          'selected_position_id':
              options.queryParameters['provider']?.toString() ?? '20',
          'summary': {
            'earned': '18400.00',
            'pending': '1200.00',
            'available': '6400.00',
            'reserved': '2800.00',
            'paid': '8000.00',
          },
          'entries': [
            {
              'id': '1',
              'order_id': '1001',
              'created_at':
                  DateTime.now()
                      .subtract(const Duration(days: 1))
                      .toUtc()
                      .toIso8601String(),
              'amount': '1200.00',
              'gross_amount': '1500.00',
              'status': 'available',
            },
            {
              'id': '2',
              'order_id': '1000',
              'created_at':
                  DateTime.now()
                      .subtract(const Duration(days: 3))
                      .toUtc()
                      .toIso8601String(),
              'amount': '2800.00',
              'gross_amount': '3500.00',
              'status': 'reserved',
            },
          ],
        };
      } else if (path.endsWith('/mobile/provider/offers/options/')) {
        body = {
          'schema_version': 1,
          'available': true,
          'reason': '',
          'selected': {},
          'companies': [
            {'id': 401, 'title': 'Демо-партнер'},
          ],
          'services': [
            {
              'id': 11,
              'title': 'Поездка с водителем',
              'category_id': 1,
              'company_id': 401,
              'resource_type': 'CAR',
              'location_type': '1',
              'location_type_title': 'dynamic',
              'location_type_locked': true,
            },
            {
              'id': 12,
              'title': 'Сопровождение',
              'category_id': 1,
              'company_id': 401,
              'resource_type': '',
              'location_type': '',
              'location_type_title': '',
              'location_type_locked': false,
            },
          ],
          'resources': [
            {
              'id': 501,
              'title': 'Автомобиль №501',
              'resource_type': 'CAR',
              'company_id': 401,
            },
          ],
          'location_types': [
            {'code': '0', 'title': 'Статическая точка исполнителя'},
            {'code': '1', 'title': 'Динамическая геолокация'},
            {'code': '2', 'title': 'Фиксированный маршрут'},
            {'code': '3', 'title': 'Адрес клиента (точная плановая точка)'},
          ],
        };
      } else if (path.endsWith('/mobile/provider/offers/')) {
        if (method == 'POST') {
          body = {
            'schema_version': 1,
            'success': true,
            'message': 'Предложение создано и отправлено на активацию.',
            'offer': _providerOffer(active: false),
          };
          status = 201;
        } else {
          body = _providerOffersPayload();
        }
      } else if (path.endsWith('/mobile/provider/availability/')) {
        final map = (options.data as Map?)?.cast<String, dynamic>() ?? {};
        if (method == 'PATCH') {
          if (map.containsKey('gap')) {
            _providerGap = int.tryParse(map['gap'].toString()) ?? _providerGap;
          }
          if (map.containsKey('available')) {
            _available = map['available'] == true;
          }
        }
        body = {
          'schema_version': 1,
          'summary': _providerAvailabilitySummary(),
          if (method == 'PATCH') 'changed_count': 1,
        };
      } else if (RegExp(
        r'/mobile/provider/offers/\d+/availability/$',
      ).hasMatch(path)) {
        final map = (options.data as Map?)?.cast<String, dynamic>() ?? {};
        if (map.containsKey('gap')) {
          _providerGap = int.tryParse(map['gap'].toString()) ?? _providerGap;
        }
        if (map.containsKey('available')) {
          _available = map['available'] == true;
        }
        body = {
          'schema_version': 1,
          'changed': true,
          'offer': _providerOffer(active: true),
          'summary': _providerAvailabilitySummary(),
        };
      } else if (path.endsWith('/providers/mine/')) {
        body = [
          {
            'id': 20,
            'user': {
              'id': 20,
              'username': '2001',
              'full_name': 'Алексей Петров',
            },
            'service_status': _available ? 'available' : 'offline',
            'available': _available,
            'service': {'id': 11, 'caption': 'Поездка с водителем'},
          },
        ];
      } else if (RegExp(r'/providers/\d+/availability/$').hasMatch(path)) {
        final map = (options.data as Map?)?.cast<String, dynamic>() ?? {};
        _available =
            map['available'] == true || map['service_status'] == 'available';
        body = {
          'success': true,
          'changed': true,
          'provider': {
            'id': 20,
            'user': {
              'id': 20,
              'username': '2001',
              'full_name': 'Алексей Петров',
            },
            'available': _available,
            'service_status': _available ? 'available' : 'offline',
            'service': {'id': 11, 'caption': 'Поездка с водителем'},
          },
        };
      } else if (path.endsWith('/profile/extensions/schema/')) {
        body = {
          'enabled': true,
          'sections': [
            {
              'code': 'driver',
              'title': 'Профессиональные данные',
              'fields': [
                {
                  'key': 'driver_license_number',
                  'label': 'Номер водительского удостоверения',
                  'type': 'string',
                  'required': true,
                },
                {
                  'key': 'experience_years',
                  'label': 'Стаж, лет',
                  'type': 'integer',
                  'required': false,
                },
              ],
            },
          ],
        };
      } else if (path.endsWith('/profile/extensions/')) {
        if (method == 'PATCH') {
          body = {
            'enabled': true,
            'sections': [
              {
                'code': 'driver',
                'title': 'Профессиональные данные',
                'values':
                    ((options.data as Map?)?['sections'] as Map?)?['driver'] ??
                    const {},
              },
            ],
          };
        } else {
          body = {
            'enabled': true,
            'sections': [
              {
                'code': 'driver',
                'title': 'Профессиональные данные',
                'values': {
                  'driver_license_number': '77 00 123456',
                  'experience_years': 8,
                },
              },
            ],
          };
        }
      } else if (_isLegalDocumentsListPath(path)) {
        final scope = _legalScope(path);
        final objectId = _legalObjectId(path);
        body = {
          'schema_version': 1,
          'enabled': true,
          'scope': scope,
          if (objectId != null) 'object_id': objectId,
          if (scope == 'order' && objectId != null) 'order_id': objectId,
          'reason': '',
          'documents': _demoLegalDocuments(scope, objectId),
        };
      } else if (_isLegalDocumentPath(path)) {
        final scope = _legalScope(path);
        final objectId = _legalObjectId(path);
        final code =
            RegExp(
              r'/(?:legal-documents|service-documents)/([^/]+)/$',
            ).firstMatch(path)!.group(1)!;
        final summary = _demoLegalDocuments(scope, objectId).firstWhere(
          (item) => item['code'] == code,
          orElse: () => const <String, dynamic>{},
        );
        if (summary.isEmpty) {
          body = {'detail': 'Правовой документ не найден'};
          status = 404;
        } else {
          body = {
            'schema_version': 1,
            'enabled': true,
            'scope': scope,
            if (objectId != null) 'object_id': objectId,
            if (scope == 'order' && objectId != null) 'order_id': objectId,
            'document': {
              ...summary,
              'unavailable_reason': '',
              'filename': '$code.txt',
              'content_format': 'plain_text',
              'content': _demoLegalDocumentContent(scope, objectId, code),
              'is_draft': false,
              'warnings': const [],
              'errors': const [],
            },
          };
        }
      } else if (RegExp(
        r'/service-categories/\d+/requirements/$',
      ).hasMatch(path)) {
        body = {
          'enabled': true,
          'ready': true,
          'requirements': [],
          'missing_fields': [],
          'missing_resources': [],
        };
      } else if (RegExp(r'/orders/\d+/handler-intents/$').hasMatch(path)) {
        final id = _idFrom(path);
        if (method == 'POST') {
          final data = (options.data as Map?)?.cast<String, dynamic>() ?? {};
          final action = data['action']?.toString() ?? '';
          _performAction(id, action);
          body = {
            'success': true,
            'message': 'Запрос передан обработчику заказа.',
            'relay': {'order_id': id, 'action': action},
          };
          status = 202;
        } else {
          body = {
            'available_actions': _orders[id]?['available_actions'] ?? const [],
          };
        }
      } else if (RegExp(r'/orders/\d+/actions/$').hasMatch(path)) {
        final id = _idFrom(path);
        if (method == 'POST') {
          final data = (options.data as Map?)?.cast<String, dynamic>() ?? {};
          body = {
            'success': true,
            'action_code': data['action'],
            'order': _performAction(id, data['action']?.toString() ?? ''),
          };
        } else {
          body = {
            'available_actions': _orders[id]?['available_actions'] ?? const [],
          };
        }
      } else if (RegExp(r'/orders/\d+/rating-state/$').hasMatch(path)) {
        body = {
          'rating_state': {
            'can_rate': true,
            'submitted': false,
            'options': _demoRatingOptions(),
          },
        };
      } else if (RegExp(r'/orders/\d+/rating/$').hasMatch(path)) {
        body = {
          'submitted': true,
          'rating_type': (options.data as Map?)?['rating_type'],
        };
        status = 201;
      } else if (RegExp(r'/orders/\d+/payment-state/$').hasMatch(path)) {
        body = {
          'success': true,
          'payment_state': {
            'can_pay': true,
            'status': 'not_paid',
            'amount': '1200.00',
          },
        };
      } else if (RegExp(r'/orders/\d+/payment/authorize/$').hasMatch(path)) {
        body = {
          'status': 'pending',
          'form_url': 'https://example.org/demo-payment',
        };
      } else if (RegExp(r'/orders/\d+/events/$').hasMatch(path)) {
        final id = _idFrom(path);
        body = {'order_id': id, 'events': _demoOrderEvents(id)};
      } else if (RegExp(r'/orders/\d+/$').hasMatch(path)) {
        final id = _idFrom(path);
        if (method == 'PATCH') {
          _orders[id]?.addAll((options.data as Map).cast<String, dynamic>());
        }
        body = _orders[id] ?? {'detail': 'not found'};
        if (!_orders.containsKey(id)) status = 404;
      } else if (path.endsWith('/orders/')) {
        if (method == 'POST') {
          final data = (options.data as Map).cast<String, dynamic>();
          final id =
              (_orders.keys.isEmpty
                  ? 1
                  : _orders.keys.reduce((a, b) => a > b ? a : b)) +
              1;
          final order = _newOrder(id, data);
          _orders[id] = order;
          body = {'success': true, 'message': 'Заказ создан', 'order': order};
          status = 201;
        } else {
          final scope =
              options.queryParameters['scope']?.toString() ?? 'accessible';
          body = _ordersForScope(scope);
        }
      } else {
        body = {'detail': 'Mock endpoint is not implemented: $method $path'};
        status = 404;
      }

      handler.resolve(
        Response<Object?>(
          requestOptions: options,
          data: body,
          statusCode: status,
        ),
      );
    });
  }

  static bool _isLegalDocumentsListPath(String path) =>
      path.endsWith('/mobile/legal/service-documents/') ||
      path.endsWith('/mobile/profile/legal-documents/') ||
      RegExp(
        r'/mobile/catalog/categories/\d+/legal-documents/$',
      ).hasMatch(path) ||
      RegExp(
        r'/mobile/catalog/services/\d+/legal-documents/$',
      ).hasMatch(path) ||
      RegExp(r'/mobile/orders/\d+/legal-documents/$').hasMatch(path);

  static bool _isLegalDocumentPath(String path) =>
      RegExp(
        r'/(?:legal-documents|service-documents)/[^/]+/$',
      ).hasMatch(path) &&
      !_isLegalDocumentsListPath(path);

  static String _legalScope(String path) {
    if (path.contains('/mobile/profile/')) return 'profile';
    if (path.contains('/mobile/catalog/categories/')) return 'category';
    if (path.contains('/mobile/catalog/services/')) return 'service_item';
    if (path.contains('/mobile/orders/')) return 'order';
    return 'service';
  }

  static int? _legalObjectId(String path) {
    final match = RegExp(
      r'/mobile/(?:catalog/(?:categories|services)|orders)/(\d+)/',
    ).firstMatch(path);
    return match == null ? null : int.parse(match.group(1)!);
  }

  static List<Map<String, dynamic>> _demoLegalDocuments(
    String scope,
    int? objectId,
  ) => switch (scope) {
    'order' => [
      {
        'code': 'order_terms',
        'title': 'Индивидуальные условия Заказа №${objectId ?? 0}',
        'kind': 'order_terms',
        'description': 'Условия, сформированные по карточке заказа.',
        'available': true,
        'unavailable_reason': '',
      },
    ],
    'category' => [
      {
        'code': 'category_rules',
        'title': 'Правила оказания услуг категории',
        'kind': 'category_rules',
        'description': 'Правила и требования выбранной категории.',
        'available': true,
        'unavailable_reason': '',
      },
    ],
    'service_item' => [
      {
        'code': 'service_agreement',
        'title': 'Условия оказания услуги',
        'kind': 'service_agreement',
        'description': 'Условия выбранного тарифа.',
        'available': true,
        'unavailable_reason': '',
      },
    ],
    'profile' => [
      {
        'code': 'service_client_agreement',
        'title': 'Соглашение Сервиса с Клиентом',
        'kind': 'user_agreement',
        'description': 'Соглашение для текущей роли пользователя.',
        'available': true,
        'unavailable_reason': '',
      },
    ],
    _ => [
      {
        'code': 'service_user_agreement',
        'title': 'Пользовательское соглашение и правила Сервиса',
        'kind': 'service_document',
        'description': 'Общий правовой документ Сервиса.',
        'available': true,
        'unavailable_reason': '',
      },
      {
        'code': 'service_terms',
        'title': 'Термины и определения Сервиса',
        'kind': 'service_document',
        'description': 'Общие термины Сервиса.',
        'available': true,
        'unavailable_reason': '',
      },
      {
        'code': 'service_privacy',
        'title': 'Политика конфиденциальности Сервиса',
        'kind': 'service_document',
        'description': 'Общие правила обработки данных.',
        'available': true,
        'unavailable_reason': '',
      },
    ],
  };

  static String _demoLegalDocumentContent(
    String scope,
    int? objectId,
    String code,
  ) => switch (code) {
    'order_terms' =>
      'Индивидуальные условия Заказа №${objectId ?? 0}\n\n'
          'Заказ выполняется в соответствии с карточкой заказа.\n'
          'Подробнее: https://example.org/orders/${objectId ?? 0}',
    'category_rules' =>
      'Правила оказания услуг категории\n\n'
          'Услуга оказывается в пределах правил выбранной категории.',
    'service_agreement' =>
      'Условия оказания услуги\n\n'
          'Документ содержит условия выбранного тарифа.',
    'service_client_agreement' =>
      'Соглашение Сервиса с Клиентом\n\n'
          'Документ сформирован для текущего пользователя.',
    _ =>
      'Правовая информация Сервиса\n\n'
          'Демонстрационный документ ShariX Open для области $scope.',
  };

  static Map<String, dynamic> _demoService(int id) {
    final ride = id == 11;
    return {
      'id': id,
      'code': ride ? 'ride' : 'support',
      'title': ride ? 'Поездка с водителем' : 'Сопровождение',
      'description':
          ride
              ? 'Заказ поездки по указанному адресу.'
              : 'Сопровождение клиента исполнителем.',
      'category': {'id': 1, 'title': 'Сопровождение и поездки'},
      'company': {'id': 1, 'title': 'Демо-поставщик'},
      'resource_type_label': '',
      'pricing': {
        'visible': true,
        'mode': 'instance',
        'summary': ride ? '1200 ₽' : '900 ₽',
        'amount_label': ride ? '1200 ₽' : '900 ₽',
        'per_time_label': '',
        'per_distance_label': '',
        'time_unit': '',
        'distance_unit': '',
      },
      'order': {'category_id': 1, 'service_id': id},
      'legal_documents': _demoLegalDocuments('service_item', id),
    };
  }

  static List<Map<String, dynamic>> _demoRatingOptions() => [
    {
      'code': 'neg',
      'score': -1,
      'label': 'Есть негативные моменты',
      'short_label': 'Негативные моменты',
      'description': 'Не хотелось бы повторять такое взаимодействие.',
    },
    {
      'code': 'ok',
      'score': 0,
      'label': 'Все прошло хорошо',
      'short_label': 'Все хорошо',
      'description': 'Взаимодействие прошло нормально, без замечаний.',
    },
    {
      'code': 'pos',
      'score': 1,
      'label': 'Лучше, чем можно было представить',
      'short_label': 'Лучше ожиданий',
      'description': 'Взаимодействие оказалось заметно лучше ожидаемого.',
    },
  ];

  static Map<String, dynamic> _demoRatingSummary() => {
    'negative': {..._demoRatingOptions()[0], 'count': 2},
    'normal': {..._demoRatingOptions()[1], 'count': 14},
    'positive': {..._demoRatingOptions()[2], 'count': 5},
    'total': 21,
  };

  Map<String, dynamic> _providerOffersPayload() => {
    'schema_version': 1,
    'summary': _providerAvailabilitySummary(),
    'active': [_providerOffer(active: true)],
    'inactive': [_providerOffer(active: false)],
  };

  Map<String, dynamic> _providerAvailabilitySummary() => {
    'active_offer_count': 1,
    'inactive_offer_count': 1,
    'available_offer_count': _available ? 1 : 0,
    'offline_offer_count': _available ? 0 : 1,
    'availability_state': _available ? 'all_available' : 'all_offline',
    'available': _available,
    'availability_is_mixed': false,
    'gap': _providerGap,
    'gap_is_mixed': false,
  };

  Map<String, dynamic> _providerOffer({required bool active}) => {
    'id': active ? 20 : 21,
    'title': active ? 'Поездка с водителем' : 'Сопровождение',
    'service': {
      'id': active ? 11 : 12,
      'title': active ? 'Поездка с водителем' : 'Сопровождение',
      'category_id': 1,
    },
    'resource': null,
    'rating_summary': _demoRatingSummary(),
    'activity': {
      'code': active ? '0' : '1',
      'label': active ? 'Активно' : 'Деактивировано',
      'active': active,
    },
    'availability': {
      'available': active && _available,
      'mode':
          !active || !_available
              ? 'offline'
              : _providerGap > 0
              ? 'gap'
              : 'online',
      'gap': _providerGap,
      'label':
          !active || !_available
              ? 'Офлайн'
              : _providerGap > 0
              ? 'Gap'
              : 'Онлайн',
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    },
  };

  List<Map<String, dynamic>> get _customerSettingsProviders => [
    {
      'id': 20,
      'title': 'Алексей Петров — Демо-партнер',
      'company_title': 'Демо-партнер',
      'service_id': 11,
      'active': true,
    },
    {
      'id': 22,
      'title': 'Мария Соколова — Демо-партнер',
      'company_title': 'Демо-партнер',
      'service_id': 11,
      'active': true,
    },
    {
      'id': 23,
      'title': 'Иван Волков — Демо-партнер',
      'company_title': 'Демо-партнер',
      'service_id': 11,
      'active': true,
    },
    {
      'id': 21,
      'title': 'Ольга Миронова — Демо-партнер',
      'company_title': 'Демо-партнер',
      'service_id': 12,
      'active': true,
    },
    {
      'id': 24,
      'title': 'Сергей Орлов — Демо-партнер',
      'company_title': 'Демо-партнер',
      'service_id': 12,
      'active': true,
    },
  ];

  Map<String, dynamic> _preferredProviderItem(Map<String, dynamic> preference) {
    final serviceId = preference['service_id'] as int;
    final providerId = preference['provider_id'] as int;
    final provider = _customerSettingsProviders.firstWhere(
      (item) => item['id'] == providerId,
      orElse:
          () => {
            'id': providerId,
            'title': 'Недоступное предложение услуги #$providerId',
            'company_title': '',
            'service_id': serviceId,
            'active': false,
          },
    );
    return {
      ...preference,
      'service': {
        'id': serviceId,
        'title':
            serviceId == 11
                ? 'Сопровождение и поездки — Поездка с водителем'
                : 'Сопровождение и поездки — Сопровождение',
      },
      'provider': provider,
    };
  }

  Map<String, dynamic> _preferredProvidersPayload(int? serviceId) {
    final preferences =
        _demoPreferredProviders
            .where(
              (item) => serviceId == null || item['service_id'] == serviceId,
            )
            .toList()
          ..sort((left, right) {
            final serviceCompare = (left['service_id'] as int).compareTo(
              right['service_id'] as int,
            );
            if (serviceCompare != 0) return serviceCompare;
            return (left['position'] as int).compareTo(
              right['position'] as int,
            );
          });
    final existingProviderIds =
        preferences
            .where((item) => item['service_id'] == serviceId)
            .map((item) => item['provider_id'])
            .toSet();
    return {
      'schema_version': 1,
      'enabled': true,
      'limit': 5,
      'selected_service_id': serviceId,
      'services': [
        {'id': 11, 'title': 'Сопровождение и поездки — Поездка с водителем'},
        {'id': 12, 'title': 'Сопровождение и поездки — Сопровождение'},
      ],
      'items': [for (final item in preferences) _preferredProviderItem(item)],
      'available_providers': [
        for (final provider in _customerSettingsProviders)
          if (serviceId != null &&
              provider['service_id'] == serviceId &&
              !existingProviderIds.contains(provider['id']))
            provider,
      ],
    };
  }

  int? _preferencePosition(int serviceId, int providerId) {
    for (final item in _demoPreferredProviders) {
      if (item['service_id'] == serviceId &&
          item['provider_id'] == providerId) {
        return item['position'] as int?;
      }
    }
    return null;
  }

  Map<String, dynamic> _manifest() => {
    'schema_version': 2,
    'contract': 'sharix.mobile.manifest',
    'service': {
      'code': profile.service.code,
      'name': profile.application.displayName,
      'short_name': profile.application.displayName,
      'description': 'Демонстрационный сервис ShariX Open',
    },
    'branding': {
      'logo_url': profile.branding.logoUrl,
      'theme': {
        'code': 'base',
        'light': _fallbackManifestLightTheme,
        'dark': _fallbackManifestDarkTheme,
      },
    },
    'links': {
      'web_url': profile.backend.baseUrl,
      'account_url': '${profile.backend.baseUrl}/my/',
      'client_request_url': '${profile.backend.baseUrl}/my/client-request/',
      'provider_request_url': '${profile.backend.baseUrl}/my/job-request/',
    },
    'maps': {
      'tile_url': profile.maps.tileUrl,
      'attribution': profile.maps.attribution,
      'initial_latitude': profile.maps.initialLatitude,
      'initial_longitude': profile.maps.initialLongitude,
      'initial_zoom': profile.maps.initialZoom,
    },
    'order_location': {
      'enabled': profile.xmpp.enabled && profile.features.backgroundLocation,
      'room_type': 'order_location',
      'approximate_radius_meters': 1000,
      'pre_start_interval_seconds': 300,
      'precise_before_start_seconds': 900,
      'precise_interval_seconds': 10,
      'distance_filter_meters': 15,
      'track': {
        'enabled': false,
        'upload_interval_seconds': 300,
        'min_point_interval_seconds': 10,
        'max_file_size_mb': 10,
        'endpoint_template':
            '/dbsynce/api/v1/mobile/orders/{order_id}/provider-track/',
      },
    },
    'auth': {
      'registration': {
        'enabled': true,
        'visible': true,
        'role': 'client',
        'api_url': '${profile.backend.baseUrl}/my/api/v1/auth/register/',
        'web_url': '${profile.backend.baseUrl}/my/auth/signup/',
      },
      'password_reset': {
        'enabled': true,
        'web_url': '${profile.backend.baseUrl}/my/auth/reset-password/',
      },
    },
    'features': {
      'customer': profile.features.customer,
      'provider': profile.features.provider,
      'payments': profile.features.payments,
      'rating': profile.features.rating,
      'constructor': profile.features.constructor,
      'maps': profile.features.maps,
      'xmpp': profile.xmpp.enabled,
      'background_location': profile.features.backgroundLocation,
      'order_location':
          profile.xmpp.enabled && profile.features.backgroundLocation,
      'order_location_track': false,
      'customer_order_settings': profile.application.topology.supportsCustomer,
      'order_events': true,
      'legal_documents': true,
    },
  };

  Map<String, dynamic> _demoClientContext() {
    final role = profile.application.topology.supportsCustomer;
    final available = role && _demoPersonalClientProfile;
    return {
      'role': role,
      'profile_exists': _demoPersonalClientProfile && role,
      'order_available': available,
      'available': available,
      'reason':
          !role
              ? 'У пользователя нет роли клиента этого Сервиса.'
              : available
              ? ''
              : 'Для личного заказа сначала создайте личный профиль клиента этого Сервиса.',
      'requires_platform_sync': false,
      'sync_enabled': false,
      'can_activate_locally': role && !_demoPersonalClientProfile,
      'account_url': '${profile.backend.baseUrl}/my/client/',
    };
  }

  Map<String, dynamic> _bootstrap() => {
    'user': {
      'id': 1,
      'username': _demoLogin,
      'full_name': 'Демо: $_demoLogin',
      'email': 'demo@example.org',
      'phone_number': '+70000000000',
      'groups': switch (profile.application.topology) {
        AppTopology.customer => ['client'],
        AppTopology.provider => ['provider'],
        AppTopology.unified => ['client', 'provider', 'METASERVICE-SUPERVISOR'],
        AppTopology.staff => ['METASERVICE-SUPERVISOR'],
      },
    },
    'client': _demoClientContext(),
    'roles': switch (profile.application.topology) {
      AppTopology.customer => ['client'],
      AppTopology.provider => ['provider'],
      AppTopology.unified => ['client', 'provider'],
      AppTopology.staff => <String>[],
    },
    'capabilities': {
      'customer_mode': profile.application.topology.supportsCustomer,
      'provider_mode': profile.application.topology.supportsProvider,
      'customer_order_settings': profile.application.topology.supportsCustomer,
      'frequent_addresses_manage':
          profile.application.topology.supportsCustomer,
      'preferred_providers_manage':
          profile.application.topology.supportsCustomer,
      'staff_mode':
          profile.features.staff &&
          (profile.application.topology == AppTopology.staff ||
              profile.application.topology == AppTopology.unified),
      'order_scopes': switch (profile.application.topology) {
        AppTopology.staff => <String>[],
        AppTopology.customer => ['client_current', 'client_history'],
        AppTopology.provider => [
          'provider_available',
          'provider_assigned',
          'provider_history',
        ],
        AppTopology.unified => [
          'client_current',
          'client_history',
          'provider_available',
          'provider_assigned',
          'provider_history',
        ],
      },
    },
    'features': _manifest()['features'],
  };

  static List<Map<String, dynamic>> _demoOrderEvents(int orderId) => [
    {
      'id': orderId * 10 + 1,
      'date': '2026-07-18T08:30:00Z',
      'body': 'Заказ создан.',
      'author': {
        'id': 1,
        'display_name': 'Демо Пользователь',
        'username': 'demo',
      },
    },
    {
      'id': orderId * 10 + 2,
      'date': '2026-07-18T08:31:00Z',
      'body': 'Source: demo:order-handler',
      'author': null,
    },
  ];

  Map<String, dynamic> _ordersForScope(String scope) {
    Iterable<Map<String, dynamic>> values = _orders.values;
    if (scope == 'provider_available') {
      values = values.where((item) => item['status_code'] == 'BOOKED');
    } else if (scope == 'provider_assigned') {
      values = values.where(
        (item) => const {
          'ASSIGNED',
          'ACCEPTED',
          'PRE_START',
          'PROCESS',
        }.contains(item['status_code']),
      );
    } else if (scope == 'client_history' || scope == 'provider_history') {
      values = values.where(
        (item) =>
            const {'DONE', 'CLOSED', 'CANCELLED'}.contains(item['status_code']),
      );
    } else if (scope == 'client_current') {
      values = values.where(
        (item) =>
            !const {
              'DONE',
              'CLOSED',
              'CANCELLED',
            }.contains(item['status_code']),
      );
    }
    return {'results': values.toList(), 'next': null, 'previous': null};
  }

  Map<String, dynamic> _performAction(int id, String action) {
    final order = _orders[id]!;
    final next = switch (action) {
      'book' => ('BOOKED', 'Размещён'),
      'take' => ('ASSIGNED', 'Назначен'),
      'accept' => ('ACCEPTED', 'Заказ подтверждён'),
      'accept_prepare' => ('PRE_START', 'Исполнитель готовится'),
      'prepare' => ('PRE_START', 'Исполнитель готовится'),
      'start' => ('PROCESS', 'Выполняется'),
      'finish' => ('DONE', 'Выполнен'),
      'cancel' => ('CANCELLED', 'Отменён'),
      'decline' || 'refuse' => ('DECLINED', 'Исполнитель отказался'),
      'force_majeure' => ('PRE_FORCEMAJEUR', 'Проверка проблемы'),
      _ => (order['status_code'] as String, order['status_name'] as String),
    };
    order['status_code'] = next.$1;
    order['status_name'] = next.$2;
    order['available_actions'] = _actions(next.$1);
    order['updated_at'] = DateTime.now().toUtc().toIso8601String();
    return order;
  }

  static int _idFrom(String path) =>
      int.parse(RegExp(r'/orders/(\d+)/').firstMatch(path)!.group(1)!);

  static Map<String, dynamic> _newOrder(int id, Map<String, dynamic> data) => {
    'id': id,
    'title': data['title'] ?? 'Новый заказ',
    'status_code': data['creation_mode'] == 'draft' ? 'TEMPLATE' : 'BOOKED',
    'status_name': data['creation_mode'] == 'draft' ? 'Черновик' : 'Размещён',
    'price': '1200.00',
    'service': {'id': data['service_id'] ?? 11, 'name': 'Поездка с водителем'},
    'client':
        data['corp_client_id'] == null
            ? {'id': 1, 'display_name': 'Демо Пользователь'}
            : null,
    'corp_client':
        data['corp_client_id'] == null
            ? null
            : {'id': data['corp_client_id'], 'legal_name': 'ООО Демо'},
    'provider': null,
    'address_start': data['address_start'] ?? '',
    'address_finish_predicted': data['address_finish_predicted'] ?? '',
    'location_start': data['location_start'],
    'location_finish_predicted': data['location_finish_predicted'],
    'available_actions': _actions(
      data['creation_mode'] == 'draft' ? 'TEMPLATE' : 'BOOKED',
    ),
    'asap': data['time_start'] == null,
    'time_start':
        data['time_start'] ?? DateTime.now().toUtc().toIso8601String(),
    'time_finish_placed': data['time_finish_placed'],
    'created_at': DateTime.now().toUtc().toIso8601String(),
    'updated_at': DateTime.now().toUtc().toIso8601String(),
  };

  static List<Map<String, dynamic>> _actions(String status) => switch (status) {
    'TEMPLATE' => [
      {'code': 'book', 'title': 'Разместить заказ', 'available': true},
    ],
    'BOOKED' => [
      {'code': 'take', 'title': 'Принять заказ', 'available': true},
      {'code': 'cancel', 'title': 'Отменить', 'available': true},
    ],
    'PENDING' => [
      {'code': 'accept', 'title': 'Принять заказ', 'available': true},
    ],
    'ASSIGNED' => [
      {
        'code': 'accept_prepare',
        'title': 'Принять и перейти к подготовке',
        'available': true,
        'transport': 'order_action',
      },
      {'code': 'decline', 'title': 'Отклонить', 'available': true},
    ],
    'ACCEPTED' => [
      {'code': 'prepare', 'title': 'Перейти к подготовке', 'available': true},
      {'code': 'decline', 'title': 'Отклонить', 'available': true},
    ],
    'PRE_START' => [
      {
        'code': 'start',
        'title': 'Начать выполнение',
        'available': true,
        'transport': 'handler_intent',
      },
      {
        'code': 'force_majeure',
        'title': 'Сообщить о проблеме',
        'available': true,
      },
    ],
    'PROCESS' => [
      {
        'code': 'finish',
        'title': 'Завершить',
        'available': true,
        'transport': 'handler_intent',
      },
      {
        'code': 'force_majeure',
        'title': 'Сообщить о проблеме',
        'available': true,
      },
    ],
    _ => const [],
  };

  static Map<int, Map<String, dynamic>> _seedOrders() => {
    101: {
      'id': 101,
      'title': 'Поездка в аэропорт',
      'status_code': 'PROCESS',
      'status_name': 'Выполняется',
      'price': '1200.00',
      'service': {'id': 11, 'name': 'Поездка с водителем'},
      'client': {'id': 1, 'display_name': 'Демо Пользователь'},
      'provider': {'id': 20, 'display_name': 'Алексей Петров', 'rating': 4.9},
      'address_start': 'Тверская улица, 1',
      'address_finish_predicted': 'Аэропорт',
      'location_start': {'latitude': 55.757, 'longitude': 37.615},
      'location_finish_predicted': {'latitude': 55.972, 'longitude': 37.414},
      'available_actions': _actions('PROCESS'),
      'payment_state': {'can_pay': true, 'status': 'not_paid'},
      'rating_state': {'can_rate': false},
      'asap': true,
      'time_start': '2026-07-18T09:00:00Z',
      'time_finish_predicted': '2026-07-18T11:00:00Z',
      'created_at': '2026-07-18T09:00:00Z',
      'updated_at': '2026-07-18T10:15:00Z',
    },
    102: {
      'id': 102,
      'title': 'Сопровождение на встречу',
      'status_code': 'BOOKED',
      'status_name': 'Размещён',
      'price': '900.00',
      'service': {'id': 12, 'name': 'Сопровождение'},
      'client': {'id': 2, 'display_name': 'Мария Иванова'},
      'provider': null,
      'address_start': 'Арбат, 10',
      'address_finish_predicted': 'Смоленская площадь, 3',
      'available_actions': _actions('BOOKED'),
      'asap': false,
      'location_type': '1',
      'time_start': '2026-07-20T12:00:00Z',
      'time_finish_placed': '2026-07-20T14:00:00Z',
      'created_at': '2026-07-18T08:30:00Z',
      'updated_at': '2026-07-18T08:30:00Z',
    },
    99: {
      'id': 99,
      'title': 'Завершённая поездка',
      'status_code': 'DONE',
      'status_name': 'Выполнен',
      'price': '650.00',
      'service': {'id': 11, 'name': 'Поездка с водителем'},
      'client': {'id': 1, 'display_name': 'Демо Пользователь'},
      'provider': {'id': 20, 'display_name': 'Алексей Петров'},
      'address_start': 'Кутузовский проспект, 1',
      'address_finish_predicted': 'Ленинский проспект, 2',
      'available_actions': const [],
      'payment_state': {'can_pay': false, 'status': 'paid'},
      'rating_state': {'can_rate': true, 'options': _demoRatingOptions()},
      'asap': false,
      'time_start': '2026-07-15T10:00:00Z',
      'time_finish_placed': '2026-07-15T11:00:00Z',
      'created_at': '2026-07-15T10:00:00Z',
      'updated_at': '2026-07-15T11:00:00Z',
    },
  };
}
