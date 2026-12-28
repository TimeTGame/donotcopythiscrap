# Профили сборки

YAML-профиль является composition root конкретного приложения. Он задаёт:

- topology;
- service code;
- API и XMPP;
- application ID и bundle ID;
- push app code;
- карты и оформление;
- background location, Bluetooth и микрофон;
- Android Firebase identifiers;
- mock/development settings.

Применение:

```bash
dart run tool/apply_profile.dart profiles/my_app.yaml
```

Генератор:

- создаёт `lib/generated/build_profile.g.dart`;
- меняет Android namespace/application ID;
- переносит `MainActivity` в пакет нового application ID;
- меняет iOS bundle ID и product name;
- добавляет только необходимые Android permissions;
- добавляет необходимые iOS usage descriptions и background modes, включая доступ к медиатеке для выбора фотографии профиля;
- создаёт `Runner.entitlements` для APNs и включает в Xcode-проекте Push Notifications и Background Modes.

Для Android каждому application ID нужен Firebase application record. Для iOS нужен собственный App ID/Bundle ID с Push Notifications и соответствующий direct-APNs variant в ShariX Push Gateway.

## Адрес сервера Open

Основной сервер задаётся в YAML-профиле одним параметром:

```yaml
backend:
  base_url: https://testopen1.sharix-app.org
```

Этот адрес используется и для бизнес-API (`api_path`), и для авторизации (`auth_path`). Чтобы подключить приложение к другому сервису, измените `backend.base_url` в используемом файле из `profiles/`, затем повторно примените профиль:

```bash
dart run tool/apply_profile.dart profiles/my_service.yaml
```

Либо повторно запустите `./tool/bootstrap.sh profiles/my_service.yaml`, если платформенные каталоги ещё только создаются. Значение по умолчанию — `https://testopen1.sharix-app.org`.

## Готовые профили testopen1

Для подключения к реальному REST API тестового Open-сервера используются профили:

- `profiles/testopen1_customer.yaml`;
- `profiles/testopen1_provider.yaml`;
- `profiles/testopen1_unified.yaml`.

В них `development.mock_api` выключен, а `backend.base_url` равен
`https://testopen1.sharix-app.org`. XMPP и push временно выключены, потому что
для них требуются отдельные реальные host/domain и push-provider credentials.

Пример применения:

```bash
dart run tool/apply_profile.dart profiles/testopen1_unified.yaml
flutter run -d "iPhone 17"
```

Demo-профили перехватывают REST-запросы локально и принимают любые логин и
пароль. Demo-сессия гарантированно живёт в текущем процессе приложения; после
полного перезапуска вход можно выполнить заново.

## Remote Demo

Профили `remote_demo_customer.yaml`, `remote_demo_provider.yaml` и
`remote_demo_unified.yaml` позволяют выбрать сервер при первом запуске. В
приложении доступны предустановленные серверы и ввод произвольного HTTPS origin
без API-пути. При смене сервера локальная авторизация очищается.

Generic demo/remote-demo icon готовится офлайн из локального исходника. Сеть
нужна только один раз, чтобы скачать исходный ShariX Open logo; сам
`apply_profile.dart`, Flutter build и Xcode Archive к wiki не обращаются:

```bash
mkdir -p tool/local_assets
curl -L --fail --retry 3 \
  'https://wiki.sharix-app.org/lib/exe/fetch.php/logo.png' \
  -o tool/local_assets/sharix_open_logo.png

dart run tool/prepare_default_icons.dart
dart run tool/apply_profile.dart profiles/remote_demo_unified.yaml
flutter run
```

`tool/local_assets/` исключён из Git. `apply_profile.dart` для `demo_*` и
`remote_demo_*` требует этот локальный файл и перед применением профиля заново
генерирует обычные `AppIcon`/`ic_launcher`. Поэтому случайно собрать demo с
устаревшей стандартной иконкой нельзя. Fixed-server branding по-прежнему
готовится отдельно через `prepare_service_build.dart`.

Remote Demo выпускается тремя отдельными приложениями App Store:

| Профиль | Название | Bundle ID | Push app code |
|---|---|---|---|
| `remote_demo_customer.yaml` | SX Open Client | `com.sharix.open.customer` | `open_customer` |
| `remote_demo_provider.yaml` | SX Open Provider | `com.sharix.open.provider` | `open_provider` |
| `remote_demo_unified.yaml` | SX Open | `com.sharix.open.unified` | `open_unified` |

После выбора сервера REST manifest и bootstrap определяют branding, доступные
функции, XMPP identity (`domain`, `muc_service`), SSL policy и шаблон комнат.
Transport endpoint по умолчанию определяется DNS SRV. Явный mobile override
допускается только полным набором `connection_host`, `connection_port` и
`connection_tls_mode`; generic `host`/`port` bootstrap не закрепляют endpoint.
В YAML XMPP только разрешён на уровне сборки; адреса XMPP не зашиваются в
универсальный бинарник. Push и background
location включены на уровне профиля и платформенного shell. Фоновый трекинг
запускается только для активного заказа исполнителя и только если выбранный
сервер публикует feature `background_location`.

## Сервисная иконка и название

Для фиксированной сервисной сборки manifest и логотип загружаются перед
сборкой:

```bash
dart run tool/prepare_service_build.dart profiles/testopen1_customer.yaml
flutter build apk
# либо
flutter build ios
```

Скрипт получает публичный манифест сервера, сохраняет настройки входа и применяет профиль.
Для логотипа внутри приложения используется `branding.logo_url`. Ссылка HTTP на том же
сервере за HTTPS-прокси загружается по HTTPS. Для сборки нужны macOS и Xcode Command Line Tools.

У приложений из `tool/launcher_icons/catalog.json` название на домашнем экране берётся из
`application.display_name`. Для выбора оформления должны совпасть адрес, идентификаторы
Android и iOS, код приложения и сценарий. Обычная подготовка через `apply_profile.dart`
оставляет стандартную иконку. Перед выпуском запускайте `prepare_service_build.dart`
последним и повторяйте для каждого профиля отдельно.

Для Assist и Drive в каталоге хранятся полноразмерные исходники из сборок Assist,
Assist Provider и Drive Lite. Для https://livingtickets.ru в каталоге закреплены
два отдельных знака «Живых городов». Светлый используется в LivingTickets
(`livingtickets_customer`), тёмный в LivingTickets Pro (`livingtickets_provider`).
Для подготовки обеих сборок по-прежнему требуется доступный манифест сервиса.
Для Coop все роли используют общий знак с четырьмя птицами. В Office у клиента
тёмный конь на светлом фоне, у Office Pro для исполнителей и сотрудников —
белый конь на тёмном фоне. Различие касается иконки запуска. Внутри Office
обе версии по-прежнему получают общий логотип из манифеста.
Остальные сервисы используют файл из манифеста.
Стиль `source` сохраняет цвета, `monochrome` переводит знак в оттенки серого,
`tealInk` и `blueInk` дают тёмный знак на светлом фоне. Для `split` нужен
прозрачный знак. Сборщик поместит его белый силуэт на двухцветное поле.
Параметр `full_bleed` заполняет холст без дополнительных полей.
Результат можно посмотреть в `.sharix_build/downloads/app_icon.png`.
Из непрозрачного холста 1024×1024 сборщик создаёт ресурсы Android и iOS.
Другие профили сохраняют название из `service.name`, отступы и фон темы.

## Регистрация в fixed-server и remote-demo сборках

Remote-demo приложение получает `manifest.auth` после выбора сервера и сразу
обновляет экран входа. Кнопка регистрации появляется только в customer и
unified, когда сервер разрешает видимую регистрацию клиентов.

Для обычной fixed-server сборки используйте:

```bash
dart run tool/prepare_service_build.dart profiles/service_customer.yaml
```

Скрипт загружает manifest до применения профиля и встраивает его блок `auth` в
`lib/generated/build_profile.g.dart` как build-time fallback. При запуске
актуальный manifest сервера имеет приоритет над встроенными значениями.

## Заявки и кабинет сотрудника

`features.tickets` включает «Поддержка → Заявки» независимо от XMPP и основной роли сборки. `features.staff` включает сценарий сотрудника. Для обоих параметров по умолчанию используется `true`. Чтобы исключить раздел из сборки, укажите `false` в YAML и примените профиль штатной командой. Генератор исключает соответствующие маршруты из релизной сборки. Сценарий «Проверки» использует тот же API и общую карточку заявки, поэтому доступен сотрудникам в сборке без отдельного подраздела «Заявки».

Профиль `unified` включает клиентские, исполнительские и рабочие сценарии. Для сборки «исполнитель + сотрудник» используйте `topology: provider` с `features.staff: true`. Для варианта только для сотрудников используйте `topology: staff`, `features.customer: false`, `features.provider: false`. Пример для реального Testopen1 — `profiles/testopen1_staff.yaml`. Права на содержимое рабочей очереди, результаты проверок и посещение определяет сервер.
