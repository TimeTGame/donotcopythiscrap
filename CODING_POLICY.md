# Coding policy: ShariX Mobile Flutter

## Статус и область действия

Документ задаёт правила изменения общего Flutter-проекта для сборок `customer`, `provider` и `unified`. Он дополняет README и документы в `docs/`, но не повторяет инструкции сборки и полный список endpoint. При расхождении сначала проверяется фактический backend contract и текущая реализация, затем документация синхронно исправляется.

## Ответственность приложения

Flutter отвечает за пользовательский интерфейс, локальное состояние экранов, безопасную сессию, применение build profile/runtime manifest и adapters к REST, XMPP, push, storage, geolocation и platform APIs. Приложение не владеет статусами, правами, ценами, доступными действиями и другими долговечными бизнес-решениями.

`dbsynce` является единым backend для web и mobile. Flutter не воспроизводит серверную матрицу lifecycle и не добавляет локальную бизнес-проверку вместо отсутствующего серверного контракта.

## Архитектурные слои

- **Presentation**: screens/widgets, навигация, форматирование и отображение готового состояния. Не вызывает HTTP/XMPP/plugins напрямую.
- **Application/controllers/providers**: orchestration сценария, lifecycle экрана и синхронизация источников.
- **Domain models/policies**: типизированные client contracts и чистые преобразования без копии серверных правил.
- **Repositories/services**: единая граница REST, XMPP, push, storage, location и native plugins.
- **Build/runtime configuration**: YAML profile определяет свойства бинарника; manifest/bootstrap — выбранный сервер, capabilities, branding и runtime settings.

## Направление зависимостей

Presentation зависит от controllers/domain; controllers — от repository abstractions; adapters/plugins реализуют abstractions. Запрещены прямой Dio/XMPP/plugin из widget, обратные импорты feature → app bootstrap и копирование общего поведения между customer/provider/unified. Различия сборок задаются composition/profile.

REST является источником долговечного бизнес-состояния. XMPP используется для чатов и согласованных live-протоколов, push — как сигнал открыть или обновить данные. Process-local XMPP offer обязан иметь стабильный event code, `offer_id`, `expires_at`, deduplication и явный result.

Техническая `events`-комната заказа доставляется через MUC/Sub: Flutter не выполняет для неё обычный MUC join, не показывает её как пользовательский чат и не запрашивает MAM. Список пользовательских комнат заказа берётся из backend `mobile/support/conversations/`, а не вычисляется по ролям локально.

`order.provider.active` является только сигналом изменения active-order состояния. Перед переключением UI приложение обязано перечитать заказ через REST и подтвердить назначенного исполнителя, active status и server-owned `policy.active_order_concurrency`. Legacy exclusive active-order overlay допустим только когда `service_allows_multiple=false`; при `true` наличие активного заказа не должно локально блокировать навигацию, handler action prompts или новые server-permitted provider offers. Flutter не воспроизводит Service/Category concurrency matrix самостоятельно. Действие lifecycle из mobile не меняет статус напрямую. Для инициативных действий `start`, `finish` и `force_majeure` приложение сначала использует уже полученный подходящий `order.action.required`, а если такого request нет — отправляет `POST /orders/<id>/handler-intents/`. Handler остаётся единственным исполнителем перехода; плановое время является reminder, а не разрешением на кнопку.

Экран «Поддержка» сохраняет прежнюю projection `rooms`/`conversations`/`diagnostics`. Активный OrderDetail дополнительно использует backend projection `order_channels`; обычные комнаты открываются только по фактическому JID от backend, а `events` и `order_location` ведут в историю заказа и карту, не запуская обычный MUC/MAM chat lifecycle.

## Источники истины, коды и контракты

- REST/XMPP contracts ищутся в `docs/BACKEND_CONTRACT.md`, typed models/repositories и фактическом backend serializer/schema.
- Доступные действия берутся из server payload; UI не выводит их из номера или подписи статуса.
- App codes, topology и build capabilities берутся из `profiles/` и `docs/BUILD_PROFILES.md`; display name не является code.
- Route/event/room codes определяются в общем typed contract и не копируются строками по screens.
- При переходе на новый schema version legacy parser не сохраняется автоматически. Отсутствующее необязательное поле использует явный current fallback, а не старый контракт «на всякий случай».

## Конфигурация

- Build profile содержит только свойства, реально фиксируемые в бинарнике: topology/app code, bundle/application IDs, native capabilities и разрешённые build features.
- Название, logo, legal, theme, registration, XMPP и payments выбранного сервера приходят через runtime manifest/bootstrap и не дублируются в profile.
- Новая настройка сначала классифицируется как build-time, runtime server contract или local user preference. Один смысл не хранится в нескольких слоях.
- Секреты не хранятся в YAML/assets. Token, password и installation identifiers — только в secure storage.
- При изменении profile schema обновляются все профили, apply/generator tools и `docs/BUILD_PROFILES.md`.
- Возможность изменения пользователем добавляется только для безопасной локальной preference; server/business settings меняются на backend.

## Локализация и заменяемая терминология

- Новый и изменяемый пользовательский текст добавляется через `gen_l10n` и ARB. Hardcoded строки допустимы только в диагностическом developer tooling.
- `lib/generated/l10n/**` — производный результат `flutter gen-l10n`, а не source-of-truth. Патчи локализации меняют только `lib/l10n/*.arb`; после применения выполняется `flutter gen-l10n`. Не включать generated localization в patch только ради синхронизации с ARB.
- Общее правило для generated artifacts: если файл детерминированно создаётся штатным generator/codegen/tool, patch изменяет source-of-truth и/или сам generator, а generated output пересоздаётся после применения. Это относится в том числе к localization, profile-generated native files, launcher icons и другим build artifacts. Исключение допустимо только если репозиторий/CI явно требует committed generated output как часть canonical source; тогда такой output включается только после regeneration на точной актуальной базе и обязательно проверяется повторным запуском generator на отсутствие diff.
- Логика использует стабильные codes/enums, а не русскую подпись. Один semantic localization key соответствует понятию и допускает будущую замену термина в конкретной locale.
- Предложения не собираются конкатенацией. Используются placeholders, plural/select и locale-aware даты, время, числа и валюты.
- Server display content показывается как server content; известные системные действия и состояния локализуются по code. Неизвестный code отображается безопасно и логируется, но не угадывается по тексту.
- При новом сценарии обновляются ARB всех поддерживаемых языков либо отдельно согласуется временный fallback.

## Execution Stage contract

- Initial Stage configuration is rendered only from the server `execution` creation DTO. `FIXED` plans remain server-controlled and are not re-sent as a client override; configurable `CATALOG`/`DYNAMIC` plans preserve the distinction between an omitted `execution_stages` field and an explicitly empty list.
- Template availability is controlled by server-provided `available_actions`. Flutter must not infer create permission from `allow_client_create`, `allow_provider_create`, current role, plan mode or template labels.
- Runtime Stage and checklist controls are rendered only when the exact action is present in the corresponding server `available_actions`. Workspace `capabilities` are coarse presentation hints; the concrete object action list is final for that object.
- After every execution mutation the application consumes or reloads the complete execution snapshot. It must not simulate Stage status, checklist status, order-completion gates, reorder permission or blocking rules locally.
- `FIXED`, `CATALOG` and `DYNAMIC` describe plan shape and initial-edit UX, not authorization rules. Server validation remains authoritative for custom stages, maximum counts, repetitions, blocking and completion.
- `order.stage.*` notification deep links open the order execution workspace. Appointments remain notification/deep-link integration only unless a separate native appointments stage is explicitly approved.

## Runtime server selection и кэш

Кэш привязан к host/server identity. После выбора другого сервера приложение немедленно обновляет manifest, branding, legal и capabilities. Старые logo/legal/session данные не используются как данные нового сервера. Ошибка загрузки нового сервера не должна тихо показывать branding предыдущего.

## Ошибки и безопасность

UI различает authentication, permission, domain conflict, validation, network и unavailable integration. 403/409 не превращаются в пустой список. Logout сначала гарантированно очищает локальный доступ и навигацию, а удалённые операции выполняются best-effort. Deep link, push и XMPP identifiers проверяются соответствующим contract.

## Сопровождение policy и README

Изменение ownership, layers, topology, contracts, profile schema, configuration, localization, XMPP/push lifecycle или обязательных проверок сопровождается предложением правки `CODING_POLICY.md` в том же патче. Уточнение policy сначала явно описывается пользователю и согласовывается.

README и профильные документы обновляются в том же этапе, если изменились фактическая сборка, запуск, возможности, backend contract, native setup или пользовательское поведение. Policy не дублирует эти инструкции.

## Обязательные проверки

- `dart format` только для затронутых Dart-файлов.
- `flutter analyze` после компилируемых изменений.
- Targeted `flutter test` для изменённого model/controller/widget contract; полный набор — при изменении общего слоя.
- Финальный Stage-15 cross-assembly closeout выполняет `tool/check_acceptance.sh`: source/artifact/ARB/language-capability guards, затем обычные полный `flutter analyze` и `flutter test`; `--source-only` не считается финальным acceptance.
- `dart run tool/apply_profile.dart <profile>` после изменения profile schema/generator и перед соответствующей build-проверкой.
- `pod install` выполняется только при изменении pods/native dependencies; `flutter clean` — при реальной необходимости, а не как универсальное лечение.
- iOS: Xcode Clean Build Folder/Archive при native, entitlements и release changes. Android: соответствующий Gradle build при Android changes.
- Нельзя заявлять о прохождении Flutter/Xcode проверки, если SDK или платформа недоступны.

## Подготовка патча

Используется последний архив или рабочее состояние пользователя; до diff проверяются частично применённые этапы. Патч проходит `patch --dry-run --batch -p1` на точной базе. Серверный и Flutter patch разделяются. Flutter — локальный репозиторий: patch-файл берётся из `~/Downloads/` и применяется из корня Flutter-проекта; `/tmp/` используется только для серверных patch-файлов. Команды применения приводятся от корня Flutter-проекта, без `git add .`.


## Tariff location policy and order maps

Provider-offer creation treats tariff `location_type` as locked when supplied by the server. Order details display planned and actual control points on an embedded map and retain the full-screen map action.

### Контракт live-геолокации заказа

- Использовать только техническую комнату `order_location`; не добавлять её в
  обычные списки бесед и не запрашивать для неё историю.
- Приблизительная позиция должна огрубляться на устройстве до сериализации XMPP;
  точная координата не должна присутствовать в таком payload.
- Состояние карты хранит только последнюю непросроченную позицию каждой роли:
  `provider`, `client`, `receiver`.
- Полученную позицию показывать только после проверки номера заказа, комнаты и
  соответствия отправителя участнику заказа.
- Пользовательское выключение передачи сохранять отдельно для заказа и роли и
  не включать повторно автоматически.
- Logout, смена сервера и завершение активного заказа обязаны останавливать
  геолокационный stream и отправку XMPP.
- Координаты не отправлять через REST. Допускается редкая контрольная загрузка
  карточки заказа для остановки sharing при смене lifecycle.

## GPX на устройстве исполнителя

GPX строится только на устройстве назначенного исполнителя и только из точных
точек динамического заказа. Live XMPP и persistence не смешивать: XMPP продолжает
передавать текущую координату, а HTTP периодически отправляет целиком актуальный
GPX. Не добавлять координаты клиента/получателя, приблизительные точки или
отдельные HTTP-запросы на каждую координату. Локальный журнал удаляется только
после подтверждённой финальной загрузки.

## Mobile notifications and active-order attention

- Structured XMPP payload `type=notification`, `version=1` is a notification event, not a chat message. It may be cached locally for presentation and read/unread state, but the mobile application does not create a server notification inbox, delivery queue or retry model.
- MAM remains the history source. Live XMPP and MAM copies are deduplicated by `notification_id`; local cache is bounded and scoped to the authenticated service/user.
- Archived MAM messages are historical presentation data. They must not recreate live `order.action.required`, location state, provider-active signals or handler response banners; active-order protocol state is driven by live handler events.
- Notification Center must not render structured notification JSON as ordinary Support/Chat content. Chat and notification presentation remain separate even when they share the same XMPP transport or room.
- `order.action.required` remains the active-order interaction protocol and is not replaced by generic Notification Center events. A full-screen provider offer uses a long/repeating attention signal; other valid action requests use a short signal. The local preference is `sound`, `vibration` or `off` and does not change server workflow.
- Mobile attention sound uses the project-owned `org.sharix.mobile/attention` native bridge and a deterministic in-app audio buffer. `tool/apply_profile.dart` must preserve this bridge when it regenerates Android `MainActivity`; do not implement the attention sound through a platform API that is ignored on iOS/Android or add a network-delivered sound dependency.
- The mobile client must not invent planned-time reminders from `planned_start`/`planned_finish`. If the backend handler wants to attract attention at a control time, it emits the existing action request; `start` and `finish` remain usable according to server `actions` independently of whether that reminder has arrived.
- Primary lifecycle actions (`accept`, `prepare`, `start`, `finish`) are visually prominent. Destructive/cancellation actions are visually separated and require explicit confirmation before submission.
- Success/result messages for order-action handoff are shown as a non-blocking top status banner rather than a bottom snackbar that covers active-order controls.

### Local appearance and navigation preferences

- The backend owns the light/dark color palettes. Mobile may persist only the user's `system` / `light` / `dark` selection; do not fork or recolor backend theme tokens locally.
- First-level drawer navigation must preserve normal navigator history (`push`, not destructive `go`) so the AppBar/system Back action returns to the previously opened page when one exists.
- Launcher icons generated from service logos use the shared `tool/icon_tools.dart` safe-area contract. Keep branding geometry centralized there instead of per-profile padding hacks.
## Stage 7.5 mobile notification/execution acceptance

- Push is a wake/navigation hint only. XMPP live traffic plus MAM replay remains
  the notification source of truth. Startup/resume catch-up and manual refresh
  must use the same Notification Center MAM synchronization path.
- `action.path` / `action.route` / `action.location` are native application
  routes. `action.url` / `action.href` are authenticated web actions; a
  root-relative web URL must be resolved against the current server `web_url`
  and opened externally, never fed to GoRouter as if it were a native route.
- Local notification cache/read state must not overwrite a still-loading cache
  snapshot. Persistence waits for cache restore and is scoped by server/service/user.
- A persisted attention preference may restore after live XMPP traffic arrives.
  An active fullscreen offer must resume its repeating attention signal after
  the preference is restored; ordinary historical/reminder messages are not
  replayed merely because settings finished loading.

## Stage 12.7 Open terminology presentation

- Installation-specific terminology is owned by Open, not Platform. Flutter reads the optional normalized terminology snapshot only from the current Open mobile manifest and therefore inherits the existing per-server manifest cache/switching behavior.
- ARB remains the canonical localization fallback. Server terminology supplies semantic noun forms, not arbitrary rendered sentences; phrase grammar stays in client localization/presentation code.
- Internal mobile models, API keys, routes, roles and Dart identifiers keep canonical names. Do not rename contracts because an Open installation chooses another display form.
- Governed user-facing labels must resolve through the shared mobile terminology helper at the presentation boundary. Missing semantic IDs/forms fall back to ARB canonical values.

## Stage 14 progressive localization and touched-screen quality

Stage 14 expands the existing ARB rule into progressive touched-screen coverage. When a Flutter screen/component/form is new or materially changed, the same change must review the whole touched surface instead of localizing only the newly added control:

- all touched user-visible client-owned strings belong in `lib/l10n/*.arb` and must have both Russian and English entries; `lib/generated/l10n/**` remains generated output;
- stable API/status/action/role codes remain untranslated internal contracts and must never be compared through localized labels;
- finite server/domain choices should be presented as localized selectors when the contract supplies stable codes; labels, units, validation/error states and legitimate no-data states must be understandable without exposing raw implementation encodings;
- a network/permission/domain error must not be rendered as an unexplained empty screen;
- after the Stage 14 language-selector foundation, an explicit user language preference may override the Service/profile default, while the existing `defaultLocale` remains the fallback;
- widget/controller tests for a touched screen cover localization-sensitive behavior and the relevant error/empty state.

Historical untouched screens may remain incomplete during the transition, but a later feature/UI change must close the local ru/en debt of that touched surface rather than adding another hard-coded fragment.

### Stage 14.2 locale preference

Flutter keeps `BuildProfile.application.defaultLocale` as the Service/default language. The persisted user preference may override it only with the supported explicit `ru` or `en` choices; unknown stored values fall back to Service. ARB message-key parity between `app_ru.arb` and `app_en.arb` is a regression invariant. Legacy Stage-12 terminology aliases without locale metadata are Russian presentation aliases and must not leak into an explicitly English UI; use localized canonical fallback unless a locale-aware alias is supplied.

## Stage 15 installation language capabilities

Flutter keeps the existing `BuildProfile.application.defaultLocale` plus persisted `service` / explicit-locale preference contract. Stage 15.2 extends the existing mobile manifest capability path with the installation's allowed `UI_LANGUAGES`; the client must intersect that list with compiled ARB locales and must not invent a second configuration endpoint or rename the existing preference semantics.

`CONTENT_LANGUAGES` and `CONTENT_PRIMARY_LANGUAGE` are content-editing capabilities, not UI-locale aliases. Content language controls may appear only when the server advertises the relevant content-localization capability and must not assume that `sharix_translations` is installed. Existing API/status/action/role identifiers stay canonical and untranslated.

Permanent acceptance tooling uses `tool/check_acceptance.sh`; do not add new stage-numbered permanent acceptance scripts after a stage is closed.
