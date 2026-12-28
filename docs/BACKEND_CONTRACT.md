# Контракт Open backend

Основной API: `/dbsynce/api/v1/`.

## Авторизация

```text
POST /my/api/v1/auth/login/
POST /my/api/v1/auth/logout/
```

## Mobile

```text
GET    /mobile/manifest/
GET    /mobile/bootstrap/
POST   /mobile/installations/
DELETE /mobile/installations/
```

## Настройки заказов Клиента

Раздел доступен только при одновременном наличии:

- `features.customer_order_settings` в manifest;
- `capabilities.customer_order_settings` в bootstrap;
- соответствующей клиентской topology/capability пользователя.

```text
GET    /mobile/customer-settings/frequent-addresses/
POST   /mobile/customer-settings/frequent-addresses/
GET    /mobile/customer-settings/frequent-addresses/<id>/
PATCH  /mobile/customer-settings/frequent-addresses/<id>/
DELETE /mobile/customer-settings/frequent-addresses/<id>/

GET    /mobile/customer-settings/preferred-providers/?service_id=<id>
POST   /mobile/customer-settings/preferred-providers/
PUT    /mobile/customer-settings/preferred-providers/reorder/
DELETE /mobile/customer-settings/preferred-providers/<id>/
```

Частый адрес всегда содержит текст и координаты. В форме заказа выбор частого
адреса только подставляет `address_start`/`address_finish` и соответствующую
точку `location_start`/`location_finish`: идентификатор частого адреса в заказ
не передаётся, а пользователь может затем изменить текст или точку вручную.

Предпочтения задаются отдельно для каждого тарифа; мобильное приложение
передаёт при reorder полный список `preference_ids` выбранного тарифа.

После выбора тарифа `GET /mobile/orders/options/` возвращает предложения в
`providers`. Для каждого предложения могут присутствовать:

```json
{
  "id": 20,
  "title": "Исполнитель",
  "service_id": 11,
  "is_preferred": true,
  "preference_position": 1
}
```

Предпочтительные предложения показываются первыми. Приложение не выбирает их
автоматически: при ручном выборе в `POST /orders/` передаётся `provider_id`, а
при автоматическом подборе поле отсутствует.

## Заказы

```text
GET /orders/?scope=client_current
GET /orders/?scope=client_history
GET /orders/?scope=provider_available
GET /orders/?scope=provider_assigned

Stage 18.2: каждый Order JSON сохраняет existing `policy` object и добавляет в него `active_order_concurrency` с `service_allows_multiple`, `category_allows_multiple` и `conflict_scope`. Flutter использует этот server-owned projection только для presentation режима: если `service_allows_multiple=false`, сохраняется legacy exclusive active-order shell; если `true`, наличие активного заказа не скрывает новые server-permitted offers и не блокирует обычную навигацию. Category matrix клиент не вычисляет.
GET /orders/?scope=provider_history

POST  /orders/
GET   /orders/<id>/
PATCH /orders/<id>/

GET  /orders/<id>/actions/
POST /orders/<id>/actions/
```

Ответ создания и выполнения действия может содержать объект в поле `order`; repository автоматически разворачивает его.

### Этапы исполнения заказа

После выбора тарифа `GET /mobile/orders/options/` возвращает объект `execution`.
Он содержит server-owned режим `FIXED`/`CATALOG`/`DYNAMIC`, разрешения начальной
настройки и шаблоны с `available_actions`. Flutter не вычисляет доступность
шаблона из роли или режима. Для server-controlled плана поле
`execution_stages` в `POST /orders/` не отправляется; для настраиваемого плана
явный пустой список означает осознанный выбор без необязательных этапов.

Runtime workspace:

```text
GET  /orders/<id>/execution/
POST /orders/<id>/execution/
```

POST использует `{"action_code": ..., "payload": {...}}`. Кнопки Stage и
checklist отображаются только из `available_actions` конкретного объекта. После
каждой мутации приложение использует новый полный execution snapshot и не
симулирует status, completion gate или reorder локально.

## Исполнитель

```text
GET   /providers/mine/
PATCH /providers/<id>/availability/
```

## Оплата и рейтинг

```text
GET  /orders/<id>/payment-state/
POST /orders/<id>/payment/authorize/
POST /orders/<id>/payment/status-sync/

GET  /orders/<id>/rating-state/
POST /orders/<id>/rating/
```

## Constructor

```text
GET   /profile/extensions/schema/
GET   /profile/extensions/
PATCH /profile/extensions/

GET   /resources/<id>/extension/schema/
GET   /resources/<id>/extension/
PATCH /resources/<id>/extension/

GET /service-categories/<id>/requirements/
```

Профиль сохраняется в формате:

```json
{
  "sections": {
    "driver": {
      "driver_license_number": "77 00 123456",
      "experience_years": 8
    }
  }
}
```


## XMPP lifecycle заказа

`GET /mobile/support/conversations/` является источником фактически
подготовленных пользовательских XMPP-комнат заказа. Flutter не синтезирует
комнаты по роли пользователя. Технические `events` и `order_location` в этот
список не входят.

`events` доставляется через MUC/Sub и используется только как сигнал перечитать
заказ через REST; обычный MUC join и MAM для неё не выполняются. Событие
`order.provider.active` с `active_mode=true` означает необходимость немедленно
перечитать заказ. Active-order UI включается только после REST-подтверждения
активного статуса и назначения текущего пользователя исполнителем.

Lifecycle-действие мобильного приложения отправляется XMPP-сообщением
`order.action.response` на `reply_to`/`handler_jid` актуального
`order.action.required`. Mobile не использует `/orders/<id>/handler-intents/`
как незаметный fallback при отсутствии XMPP request.

## Геолокация

REST хранит только координаты, являющиеся бизнес-состоянием заказа:

```text
location_start
location_finish_predicted
location_start_real
location_finish_real
```

Live-location передаётся через XMPP и в REST не сохраняется.

## Публичные параметры регистрации

Login screen читает из `GET /mobile/manifest/` блок:

```json
{
  "auth": {
    "registration": {
      "enabled": true,
      "visible": true,
      "role": "client",
      "api_url": "https://open.example/my/api/v1/auth/register/",
      "web_url": "https://open.example/my/auth/signup/"
    },
    "password_reset": {
      "enabled": true,
      "web_url": "https://open.example/my/auth/reset-password/"
    }
  }
}
```

Регистрация показывается только в customer/unified-сборках. Пароль передаётся
только на `registration.api_url` того же origin, что и выбранный API-сервер.
Восстановление пароля открывается во внешнем браузере по опубликованному
`password_reset.web_url`.

## Native push transport

The Flutter application does not embed a Push Gateway API key and does not use
FlutterFire on Apple platforms.

- iOS registers directly with APNs and sends the APNs device token to
  `POST /mobile/installations/` with `platform: ios`.
- Android obtains an FCM token through the native Android Firebase Messaging SDK
  and sends it to the same endpoint with `platform: android`.
- The Open backend supplies the authenticated user, roles and configured push
  environment, then forwards the installation to ShariX Push Gateway.
- The gateway application variant decides whether the token is delivered with
  `provider: apns` or `provider: fcm`.

For direct APNs the gateway variant topic must exactly match the iOS Bundle ID.
TestFlight and App Store builds use the production APNs endpoint. Development
builds signed with a development provisioning profile require a sandbox APNs
variant and a matching Open push environment.

## Предзаполнение создания заказа

Переход на `/order/new` может передавать параметры категории, тарифа,
Provider, ресурса, маршрута и времени. Значения, присутствующие в URL,
считаются заданными предыдущим экраном или предложением и в форме не
редактируются.

Для предложения карты `prefill` поддерживает обе точки маршрута:

```json
{
  "service_category_id": 1,
  "service_id": 11,
  "provider_id": 20,
  "resource_id": 501,
  "address_start": "Начало",
  "location_start": {"latitude": 55.7, "longitude": 37.6},
  "address_finish_predicted": "Завершение",
  "location_finish_predicted": {"latitude": 55.8, "longitude": 37.7}
}
```

Flutter передаёт `resource_id` и в `GET /mobile/orders/options/`, и в
`POST /orders/`. Несовместимость выбранного Provider с ресурсом блокирует
создание заказа, при этом зафиксированные значения не заменяются автоматически.


## XMPP diagnostics

When the manifest feature `xmpp_diagnostics` is true, the Support screen shows
a read-only Diagnostics section. Incoming direct messages from handler JIDs
are recorded before business parsing, so malformed, expired, or rejected
`order.action.required` payloads remain visible for troubleshooting.

The backend also publishes read-only diagnostic descriptors for accessible
`order_location` rooms. Flutter records incoming and outgoing
`order.location.update` / `order.location.sharing` stanzas plus local join and
retry transport events into the matching diagnostic conversation. Diagnostic
opening never performs an additional MUC join or MAM request; the technical
room remains excluded from ordinary Support conversations.

## Assigned Provider acceptance and payment customer actions

When an authenticated assigned Provider may confirm an `ASSIGNED` order, the
order DTO exposes `accept_prepare` with `transport=order_action`. The client
submits it through `POST /dbsynce/api/v1/orders/<id>/actions/`; it must not
synthesize status transitions. The server persists the canonical
`ASSIGNED -> ACCEPTED -> PRE_START` sequence. XMPP `accept` is another transport
into the same server-side use case.

If the PRE_START payment gate is waiting for a client card, the authoritative
order `payment_state` contains `status=requires_customer_action` and:

```json
{
  "customer_action": {
    "required": true,
    "code": "bind_card",
    "target": "client",
    "reason": "no_ready_binding"
  }
}
```

`bind_card` is acquiring-provider-neutral. Mobile opens its local `/payments`
screen for the actual client and shows a persistent action on OrderDetail.
Providers see only a generic waiting-for-client message. A real acquiring error
remains `status=failed` and must never be interpreted as `bind_card`.

The server may additionally send the compact XMPP event
`order.customer.action.required`; it is only a wake/navigation hint. REST
`payment_state` remains authoritative.

## Инициативные действия handler и чаты заказа

Для `PRE_START` действие `start`, для `PROCESS` действие `finish`, а также явное `force_majeure` могут быть инициированы пользователем без предварительного `order.action.required`. Если актуальный XMPP request уже есть, Flutter отвечает на него; иначе отправляет `POST /orders/<id>/handler-intents/`. Endpoint только передаёт intent текущему handler и не меняет статус заказа напрямую.

`GET /mobile/support/conversations/` дополнительно возвращает `order_channels`. Исторические `rooms`, `conversations` и `diagnostics` сохраняют семантику экрана «Поддержка». В `order_channels` пользовательские комнаты заказа появляются только по фактически обнаруженному backend JID. Технические `events` и `order_location` приходят как `kind=auxiliary`: OrderDetail открывает соответственно «Ход заказа» и карту, не запускает для них обычный MUC join/MAM. Активный OrderDetail (`PRE_START`, `PROCESS`, active force-majeure branch) показывает `order_channels` отдельным блоком «Чаты заказа».

## Additional spending (Stage 7.6)

Mobile uses the same server-owned additional-spending contract as Web:

```text
GET  /orders/<id>/additional-spending/
POST /orders/<id>/additional-spending/policy/
POST /orders/<id>/additional-purchases/
POST /orders/<id>/additional-purchases/<purchase_public_id>/proof/
POST /orders/<id>/additional-purchases/<purchase_public_id>/confirm/
POST /orders/<id>/additional-purchases/<purchase_public_id>/cancel/
```

The snapshot is authoritative for policy, totals, purchases and
`available_actions`. Flutter must not infer purchase, proof, confirmation,
cancellation or policy-edit permissions from the current role, lifecycle or
amount. Stage expense entry is shown only for the exact Stage action
`additional_purchase.create`.

The OrderDetail entry is shown only after the server snapshot contains at least
one permitted action or a visible purchase record. A client may still open the
policy editor before purchases are enabled; closed orders retain read-only
expense history. Empty, loading or unavailable snapshots do not advertise an
expenses screen. The existing auto-dispose snapshot provider shares one read
between consumers and is invalidated on committed-order signals/actions.

Expense proof is multipart field `proof` and is uploaded as a file; it is not
embedded in Order JSON. Supported mobile picker paths are camera, image and
file (JPEG/PNG/PDF). Receipt downloads use the authenticated application HTTP
client before opening a temporary local copy.

The optional `payment_breakdown` object is parsed without local financial
calculation. Until the payment backend supplies that object, Flutter does not
invent service, fee or provider-earnings amounts from the expense totals.

## Заявки и рабочий кабинет

Заявки используют `tickets/api/v1/user/` с `scope=mine|created|read`, `limit` и `offset`. `read` ограничивается тем же объектным доступом, что и на сайте. У детали заявки есть подмаршруты `comments/`, `events/`, `attachments/` и `status/`. Доступные переходы берутся из `available_statuses`; заявки заказов используют штатный сценарий заказа. Вложения скачиваются с авторизацией приложения. Изображения открываются в карточке, PDF и прочие файлы можно передать системному приложению для просмотра или сохранения. Для заявок с `verification.specialized` рабочий кабинет показывает тот же экран и отправляет результат ручной проверки вместе с разрешённым переходом через `status/`.

Встречи читаются из `my/appointments/api/responsible/?all=1`. Сервер возвращает встречи, за которые отвечает сотрудник, либо все встречи при наличии права управления. Отметка посещения отправляется через `bookings/<uuid>/attendance/` только по `available_actions.attendance`. Ссылка подключения берётся из ответа встречи. При отсутствии модуля интерфейс показывает недоступность встреч отдельно от заявок.
