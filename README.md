# ShariX Mobile Flutter

Конфигурируемая Flutter-основа для мобильных приложений сервисов на базе
ShariX Open.

Один исходный код используется для клиентского, исполнительского и
объединённого приложения. Состав конкретной сборки задаётся YAML-профилем,
remote manifest, возможностями пользователя и действиями, разрешёнными
backend для конкретного объекта.

Проект ориентирован на Android и iOS. Web и desktop-сборки не входят в
текущую поддерживаемую конфигурацию.

## Содержание

- [Назначение и принципы](#назначение-и-принципы)
- [Варианты приложения](#варианты-приложения)
- [Что реализовано](#что-реализовано)
- [Требования к окружению](#требования-к-окружению)
- [Структура репозитория](#структура-репозитория)
- [Профили сборки](#профили-сборки)
- [Брендинг и стили](#брендинг-и-стили)
- [Первоначальная подготовка](#первоначальная-подготовка)
- [Запуск приложения](#запуск-приложения)
- [Сборка](#сборка)
- [Coding policy](#coding-policy)
- [Проверки](#проверки)
- [Патчи и Git](#патчи-и-git)
- [Версионирование и release](#версионирование-и-release)
- [Диагностика](#диагностика)
- [Дополнительная документация](#дополнительная-документация)

## Назначение и принципы

ShariX Mobile Flutter — не мобильная копия Django-интерфейса. Это отдельный
клиент, который использует Open backend как источник бизнес-состояния и не
дублирует серверные правила переходов.

Основные принципы:

1. **Backend является источником истины.** Статусы, доступность действий,
   ограничения и результаты операций определяются сервером.
2. **Один общий код не должен становиться сервисно-зависимым.** Различия между
   инсталляциями сначала выражаются через профиль, manifest, capabilities или
   отдельный gateway.
3. **Функции включаются несколькими независимыми уровнями.** Наличие кода в
   бинарнике само по себе не даёт пользователю доступ к функции.
4. **REST хранит бизнес-состояние.** XMPP используется для сообщений,
   live-location и компактных событий, push — для доставки уведомления и
   deep link.
5. **Секреты не входят в исходный код и профили.** Токены хранятся в secure
   storage, серверные ключи не включаются в мобильное приложение.
6. **Android и iOS считаются равноправными целевыми платформами.** Изменение
   общей функции должно учитывать обе платформы либо иметь явную платформенную
   абстракцию.

Фактическая доступность функции определяется пересечением:

```text
build profile
∩ remote manifest
∩ bootstrap capabilities
∩ available_actions конкретного объекта
```

## Варианты приложения

| Topology | Назначение | Клиентские функции | Исполнительские функции |
|---|---|---:|---:|
| `customer` | Приложение заказчика | Да | Нет |
| `provider` | Приложение исполнителя | Нет | Да |
| `unified` | Единое приложение | Да | Да |

В `unified` нет переключателя «Клиент / Исполнитель». Меню собирается
динамически. Пользователь с обеими ролями может одновременно видеть, например:

- «Разместить заказ»;
- «Мои заказы»;
- «Доступные заказы»;
- «Заказы к выполнению»;
- «Мои предложения»;
- «Поддержка»;
- «Профиль».

Topology задаёт максимальный состав бинарника. Реальный доступ определяется
данными `/mobile/manifest/`, `/mobile/bootstrap/` и `available_actions`.

## Что реализовано

- YAML-профили, remote manifest и генерация native-конфигурации;
- клиентское, исполнительское и объединённое приложения из одного исходного
  кода;
- динамическое название, логотип и Material 3 theme из mobile manifest;
- генерация системного названия и иконок Android/iOS для брендированной
  сервисной сборки;
- remote-demo с выбором сервера до авторизации и локальным кешем manifest;
- авторизация через Open, безопасное хранение токена и автоматический сброс
  недействительной сессии после HTTP 401;
- профиль пользователя с общим web/mobile аватаром; выбранное на устройстве фото
  уменьшается до отправки, а сервер повторно проверяет и нормализует изображение;
- единое меню на основе topology, manifest features и capabilities пользователя;
- «Поддержка → Заявки» с обсуждениями, вложениями и доступными переходами статуса;
- сценарий «Сотрудник» со встречами, отметкой посещения и результатами проверок;
- каталог категорий, тарифов и юридических документов;
- личные и корпоративные заказы, backend-driven `available_actions` и рейтинг
  `pos`, `ok`, `neg`;
- общая геокодировка и `AddressPointPicker` для адреса и координат;
- управление частыми адресами и предпочтительными исполнителями в клиентской
  и объединённой сборках;
- подстановка частых адресов вместе с координатами в начальную и конечную
  точки формы заказа с сохранением ручного ввода и выбора на карте;
- ручной выбор исполнителя в форме заказа с приоритетной маркировкой
  предпочтительных предложений и сохранением автоматического подбора;
- управление Online/Offline и Gap исполнителя для всех или отдельных
  предложений;
- платежные карты клиента через backend facade и сведения о заработке
  исполнителя;
- карта доступных предложений и ресурсов;
- создание предложений, просмотр собственных и партнёрских ресурсов;
- динамические дополнительные поля ресурса через адаптер конструктора;
- graceful degradation при отключённых `payments`, `sharix_legal` и
  `sharix_service_constructor`;
- экран «Поддержка» со всеми доступными XMPP-комнатами, roster-беседами и MAM-историей;
- XMPP-сообщения, технические `order.*` события и live-location;
- Firebase Messaging и регистрация установки через Open backend;
- локальный demo API, а также интерфейсы расширения для Bluetooth и голосовых
  сообщений.

## Поддерживаемые платформы

| Платформа | Статус |
|---|---|
| Android | Основная поддерживаемая платформа |
| iOS | Основная поддерживаемая платформа |
| Web | Не входит в текущую целевую конфигурацию |
| macOS | Не входит в текущую целевую конфигурацию |
| Windows/Linux | Не входят в текущую целевую конфигурацию |

Flutter может показывать Chrome или macOS среди доступных устройств. Это не
означает, что проект заявляет поддержку этих платформ.

## Требования к окружению

Ограничения SDK определены в `pubspec.yaml`:

```yaml
environment:
  sdk: '>=3.7.0 <4.0.0'
  flutter: '>=3.35.0'
```

Для разработки требуются:

- Flutter SDK и Dart;
- Git;
- Python 3 для структурной проверки `tool/verify_source.py`;
- Android Studio или Android SDK для Android;
- совместимый JDK для Android toolchain;
- macOS и Xcode для iOS;
- установленный iOS Simulator Runtime;
- CocoaPods для iOS-зависимостей.

Проверка окружения:

```bash
flutter --version
dart --version
flutter doctor -v
```

Все обязательные пункты для выбранной платформы должны быть отмечены как
доступные. Предупреждения по неподдерживаемым платформам можно оценивать
отдельно.

## Структура репозитория

```text
.
├── android/                    Android platform shell
├── assets/                     Изображения и другие ресурсы
├── docs/                       Расширенная документация
├── ios/                        iOS platform shell
├── lib/
│   ├── generated/              Сгенерированный build profile
│   ├── l10n/                   ARB-файлы локализации
│   ├── main.dart               Точка входа
│   └── src/
│       ├── app/                Корневой UI, router, menu policy, theme
│       ├── audio/              Интерфейс голосовых сообщений
│       ├── auth/               Авторизация и сессия
│       ├── bluetooth/          Интерфейс Bluetooth gateway
│       ├── catalog/            Каталог услуг и тарифов
│       ├── config/             Модель build profile
│       ├── constructor/        Динамические профессиональные профили
│       ├── core/               Сеть, storage, общие модели и providers
│       ├── customer_settings/  Частые адреса и предпочтения Клиента
│       ├── dashboard/          Главный экран
│       ├── legal/              Юридические документы
│       ├── location/           Геолокация и выбор адреса
│       ├── maps/               Карта предложений и ресурсов
│       ├── messaging/          XMPP и сообщения
│       ├── orders/             Заказы
│       ├── payments/           Карты и заработок
│       ├── profile/            Профиль пользователя
│       ├── provider/           Предложения и доступность исполнителя
│       ├── push/               Push-уведомления
│       └── resources/          Ресурсы исполнителя и Партнёров
├── profiles/                   YAML-профили приложений
├── test/                       Автоматизированные проверки
├── tool/
│   ├── apply_profile.dart      Генерация Flutter/native-конфигурации
│   ├── bootstrap.sh            Создание platform shell и подготовка
│   ├── check.sh                Полный набор проверок
│   └── verify_source.py        Структурная проверка без Flutter SDK
├── analysis_options.yaml       Настройки analyzer и lint
├── l10n.yaml                   Настройки локализации
└── pubspec.yaml                Пакет, версии и зависимости
```

## Профили сборки

YAML-профиль является composition root конкретного приложения. Он задаёт:

- topology и код приложения;
- service code;
- имя приложения и локаль;
- Android application ID;
- iOS bundle ID и minimum deployment target;
- REST API и путь авторизации;
- XMPP host/domain/MUC;
- push app code;
- включённые функции;
- карту и начальную координату;
- оформление;
- параметры Firebase;
- параметры геолокации;
- mock API и техническое логирование.

Пример фрагмента:

```yaml
application:
  code: testopen1_customer
  topology: customer
  display_name: ShariX Open Test
  default_locale: ru

identity:
  android_application_id: org.sharix.open.test.customer
  ios_bundle_id: org.sharix.open.test.customer
  ios_minimum_version: '15.0'

backend:
  base_url: https://testopen1.sharix-app.org
  api_path: /dbsynce/api/v1
  auth_path: /my/api/v1/auth

features:
  customer: true
  provider: false
  maps: true
  background_location: false
```

### Готовые профили

| Профиль | Backend | Mock API | Topology |
|---|---|---:|---|
| `profiles/demo_customer.yaml` | Локальный interceptor | Да | `customer` |
| `profiles/demo_provider.yaml` | Локальный interceptor | Да | `provider` |
| `profiles/demo_unified.yaml` | Локальный interceptor | Да | `unified` |
| `profiles/remote_demo_customer.yaml` | Выбирается при запуске | Нет | `customer` |
| `profiles/remote_demo_provider.yaml` | Выбирается при запуске | Нет | `provider` |
| `profiles/remote_demo_unified.yaml` | Выбирается при запуске | Нет | `unified` |
| `profiles/testopen1_customer.yaml` | `testopen1.sharix-app.org` | Нет | `customer` |
| `profiles/testopen1_provider.yaml` | `testopen1.sharix-app.org` | Нет | `provider` |
| `profiles/testopen1_unified.yaml` | `testopen1.sharix-app.org` | Нет | `unified` |
| `profiles/testopen1_staff.yaml` | `testopen1.sharix-app.org` | Нет | `staff` |
| `profiles/assist_*.example.yaml` | Шаблон | Нет | Все варианты |

Demo-профили перехватывают REST-запросы локально и принимают любые непустые
логин и пароль. Они предназначены для проверки UI и базовой навигации, но не
подтверждают совместимость с реальным backend.

`remote_demo_*` создают три App Store-бинарника с выбором API-сервера до
входа:

- **SX Open Client** — `com.sharix.open.customer`, push app code `open_customer`;
- **SX Open Provider** — `com.sharix.open.provider`, push app code `open_provider`;
- **SX Open** — `com.sharix.open.unified`, push app code `open_unified`.

Manifest, branding и доступные функции загружаются после выбора сервера.
XMPP transport endpoint не зашивается в remote-demo YAML. После входа приложение
берёт `domain`, `muc_service`, SSL и шаблон комнат из `/mobile/bootstrap/` выбранного
API-сервера. По умолчанию native-клиент выполняет DNS SRV discovery. Явный transport
override допускается только полным набором `connection_host`, `connection_port` и
`connection_tls_mode` (`starttls` или `direct_tls`); generic `host`/`port` bootstrap
не считаются mobile endpoint. Профили включают push и background
location; фоновый трекинг фактически запускается только для активного заказа
исполнителя и при серверной feature `background_location`.

Профили `testopen1_*` используют реальный REST API. Для брендированной сборки
они применяются через `tool/prepare_service_build.dart`, который получает
название, логотип и цвета из mobile manifest. В профилях `testopen1_*` XMPP
использует отдельный домен `ej.testopen1.sharix-app.org` и MUC-сервис
`chat.ej.testopen1.sharix-app.org`. Transport host/port не закрепляются: при
отсутствии полного `connection_*` override клиент использует DNS SRV discovery;
push по-прежнему зависит от наличия
Firebase credentials конкретной сборки.

### Применение профиля

Для demo и remote-demo используется базовый генератор. Перед первым таким
применением один раз скачайте generic ShariX Open logo в локальный gitignored
каталог; последующие сборки используют только этот локальный файл:

```bash
mkdir -p tool/local_assets
curl -L --fail --retry 3 \
  'https://wiki.sharix-app.org/lib/exe/fetch.php/logo.png' \
  -o tool/local_assets/sharix_open_logo.png

dart run tool/prepare_default_icons.dart

Генератор launcher icon использует общий safe-area contract из `tool/icon_tools.dart`: логотип занимает 896 px из 1024 px canvas (по 64 px поля с каждой стороны). Это вдвое меньше прежнего белого поля и одинаково применяется к default и service branding.
dart run tool/apply_profile.dart profiles/demo_customer.yaml
dart run tool/apply_profile.dart profiles/remote_demo_unified.yaml
```

`apply_profile.dart` для `demo_*`/`remote_demo_*` сам регенерирует `AppIcon` и
Android `ic_launcher` из локального исходника и никогда не скачивает icon во
время build/archive.

Для фиксированной сервисной сборки используется подготовка брендинга:

```bash
dart run tool/prepare_service_build.dart \
  profiles/testopen1_customer.yaml
```

`prepare_service_build.dart` сначала вызывает `apply_profile.dart`, затем
загружает `/mobile/manifest/` и заменяет системное название, логотип и иконки
данными конкретного сервиса. После этой команды нельзя повторно запускать
`apply_profile.dart` перед сборкой: он вернёт название и AppIcon из YAML.

Базовый генератор:

- создаёт `lib/generated/build_profile.g.dart`;
- меняет Android namespace и application ID;
- переносит `MainActivity` в пакет нового application ID;
- меняет iOS bundle ID, product name и deployment target;
- добавляет только нужные Android permissions;
- добавляет iOS usage descriptions и background modes.

После изменения YAML-профиля его нужно применить повторно. Для реальной
брендированной сборки повторно выполняется именно `prepare_service_build.dart`.

### Политика профилей

1. `*.example.yaml` можно хранить в Git.
2. Реальные секреты в YAML не помещаются.
3. `lib/generated/build_profile.g.dart` не редактируется вручную.
4. Исправление генерации выполняется в `tool/apply_profile.dart`.
5. Native permissions должны формироваться генератором, а не вручную для
   отдельной инсталляции.
6. Новый параметр профиля сначала добавляется в валидацию и модель
   `BuildProfile`, затем в example-профили и документацию, после этого — в
   прикладной код.
7. Перед запуском и каждой release-сборкой явно применяется нужный профиль.
8. Для параллельной сборки нескольких профилей используются отдельные
   checkout, Git worktree или CI workspace. Один рабочий каталог не должен
   одновременно собирать несколько профилей, поскольку генератор изменяет
   native shell.

## Брендинг и стили

### Два уровня брендинга

Брендинг разделён на runtime и build-time.

**Runtime branding** загружается из анонимного endpoint:

```text
GET /dbsynce/api/v1/mobile/manifest/
```

Manifest задаёт:

- `service.name` и `service.short_name`;
- `branding.logo_url`;
- `branding.theme.code`;
- `branding.theme.light` и `branding.theme.dark` с итоговыми CSS-токенами активной серверной темы.

Эти значения используются внутри приложения сразу после загрузки manifest.
Если сервер временно недоступен, применяется сохранённый локальный manifest и
логотип. Если в manifest отсутствует отдельный цветовой токен, приложение
использует встроенную базовую светлую или тёмную палитру. В профиле сборки
остаётся только fallback URL логотипа; отдельные build-time цвета не задаются.

**Build-time branding** определяет системное название приложения и иконку на
рабочем столе. Они входят в APK/IPA и не могут быть изменены HTTP API после
установки. Для них используется:

```bash
dart run tool/prepare_service_build.dart profiles/<service_profile>.yaml
```

Команда работает на macOS с Xcode Command Line Tools, требует непустой
`branding.logo_url` и создаёт:

```text
.sharix_build/manifest.json
.sharix_build/downloads/service_logo.png
.sharix_build/downloads/app_icon.png
assets/images/generated_service_logo.png
android/app/src/main/res/mipmap-*/sharix_service_icon.png
ios/Runner/Assets.xcassets/ServiceAppIcon.appiconset/
```

Android получает `android:label` и `@mipmap/sharix_service_icon`; iOS получает
`CFBundleDisplayName` и `ServiceAppIcon`.

### Правила оформления Flutter UI

- тема строится централизованно в `lib/src/app/theme.dart`;
- серверные цвета имеют приоритет над YAML fallback;
- widgets используют `Theme.of(context).colorScheme`, а не жёстко заданные
  сервисные цвета;
- логотип выводится через общий `ServiceLogo`, а не отдельными `Image.network`
  на каждом экране;
- локальная feature не создаёт параллельный `ThemeData`;
- смысловые состояния не кодируются только цветом;
- длинные названия проверяются на overflow и используют `Flexible`, `Expanded`,
  `maxLines` и `TextOverflow.ellipsis`;
- `remote_demo_*` сохраняет универсальное системное имя и generic ShariX Open
  AppIcon, сгенерированный из локального `tool/local_assets/sharix_open_logo.png`;
  логотип и цвета выбранного сервера применяются только внутри приложения.

### Проверка подготовленного брендинга

```bash
python3 - <<'PY'
import json
manifest = json.load(open('.sharix_build/manifest.json'))
print(manifest['service']['name'])
print(manifest['branding']['logo_url'])
PY

/usr/libexec/PlistBuddy \\
  -c 'Print :CFBundleDisplayName' \\
  ios/Runner/Info.plist

grep -n 'ASSETCATALOG_COMPILER_APPICON_NAME' \\
  ios/Runner.xcodeproj/project.pbxproj | sort -u

grep -n 'android:label\|android:icon' \\
  android/app/src/main/AndroidManifest.xml
```

Для iOS ожидается `ServiceAppIcon`, для Android —
`@mipmap/sharix_service_icon`.

## Первоначальная подготовка

### Когда `android/` и `ios/` уже присутствуют

```bash
flutter pub get
dart run tool/apply_profile.dart profiles/demo_unified.yaml
flutter gen-l10n
```

### Когда platform shell отсутствует

```bash
./tool/bootstrap.sh profiles/demo_unified.yaml
```

`bootstrap.sh`:

1. проверяет наличие Flutter SDK;
2. при отсутствии `android/` или `ios/` создаёт стандартный Flutter project во
   временной директории;
3. копирует только platform shell и `.metadata`;
4. выполняет `flutter pub get`;
5. применяет выбранный профиль;
6. генерирует локализацию.

Существующие Flutter-исходники и документация не перезаписываются.

## Запуск приложения

### Demo без реального backend

Клиентское приложение:

```bash
dart run tool/apply_profile.dart profiles/demo_customer.yaml
flutter run
```

Исполнительское приложение:

```bash
dart run tool/apply_profile.dart profiles/demo_provider.yaml
flutter run
```

Объединённое приложение:

```bash
dart run tool/apply_profile.dart profiles/demo_unified.yaml
flutter run
```

### Remote demo с выбором сервера

```bash
dart run tool/apply_profile.dart profiles/remote_demo_unified.yaml
flutter run
```

Этот вариант сохраняет универсальные системные название и иконку. Сервер,
логотип и тема выбираются при запуске.

### Брендированный запуск против `testopen1`

Клиентское приложение:

```bash
dart run tool/prepare_service_build.dart \
  profiles/testopen1_customer.yaml
flutter run
```

Исполнительское приложение:

```bash
dart run tool/prepare_service_build.dart \
  profiles/testopen1_provider.yaml
flutter run
```

Объединённое приложение:

```bash
dart run tool/prepare_service_build.dart \
  profiles/testopen1_unified.yaml
flutter run
```

После `prepare_service_build.dart` не выполняется повторный
`apply_profile.dart`.

### Выбор устройства

```bash
flutter devices
flutter run -d <DEVICE_ID>
```

Запуск по идентификатору надёжнее запуска по отображаемому имени устройства.

### Режимы Flutter

```bash
flutter run --debug
flutter run --profile
flutter run --release
```

- `debug` — разработка, DevTools и hot reload;
- `profile` — измерение производительности;
- `release` — поведение, близкое к публикуемой сборке.

### Команды активного `flutter run`

```text
r  Hot reload
R  Hot restart
h  Список команд
d  Отключить flutter run, оставив приложение запущенным
c  Очистить терминал
q  Завершить приложение и flutter run
```

### iOS Simulator

```bash
cd ~/Documents/Development/sharix-mobile-flutter

dart run tool/prepare_service_build.dart \
  profiles/testopen1_customer.yaml
open -a Simulator
flutter devices
flutter run -d <IOS_SIMULATOR_DEVICE_ID>
```

Пример запуска по имени, если оно совпадает с выводом `flutter devices`:

```bash
flutter run -d "iPhone 17"
```

Список доступных симуляторов:

```bash
xcrun simctl list devices available
```

Запуск конкретного симулятора:

```bash
xcrun simctl boot "iPhone 17"
open -a Simulator
flutter run -d "iPhone 17"
```

Если симулятор уже находится в состоянии `Booted`, повторная команда `boot`
может вернуть соответствующее сообщение. Это не требует исправления.

#### Когда нужен полный перезапуск iOS

| Изменение | Hot reload | Hot restart | Полная пересборка |
|---|---:|---:|---:|
| Dart UI | Обычно | Иногда | Нет |
| Providers и состояние | Иногда | Да | Нет |
| `Info.plist` | Нет | Нет | Да |
| Bundle ID | Нет | Нет | Да |
| Permissions | Нет | Нет | Да |
| Pod dependency | Нет | Нет | Да |
| Swift/Objective-C | Нет | Нет | Да |

Полный цикл после изменения native configuration:

```bash
# В терминале flutter run нажать q, затем:
flutter clean
flutter pub get
dart run tool/prepare_service_build.dart \
  profiles/testopen1_customer.yaml

xcrun simctl uninstall booted \
  org.sharix.open.test.customer 2>/dev/null || true

flutter run -d <IOS_SIMULATOR_DEVICE_ID>
```

Удаление приложения полезно при повторной проверке permission prompt.

Проверка `Info.plist`:

```bash
plutil -lint ios/Runner/Info.plist
```

Проверка конкретного permission description:

```bash
/usr/libexec/PlistBuddy \
  -c "Print :NSLocationWhenInUseUsageDescription" \
  ios/Runner/Info.plist
```

### Физический iPhone

1. Подключите устройство к Mac.
2. Включите Developer Mode на устройстве.
3. Откройте workspace:

```bash
open ios/Runner.xcworkspace
```

4. В Xcode выберите Team, проверьте bundle ID и signing.
5. Выполните:

```bash
flutter devices
flutter run -d <IPHONE_DEVICE_ID>
```

Для push и фоновых возможностей дополнительно проверяются entitlements,
provisioning profile, Push Notifications и Background Modes.

### Android Emulator

Просмотр и запуск эмуляторов:

```bash
flutter emulators
flutter emulators --launch <EMULATOR_ID>
flutter devices
flutter run -d <ANDROID_DEVICE_ID>
```

Эмулятор также можно запустить через:

```text
Android Studio → Device Manager → Start
```

Удаление предыдущей установки:

```bash
adb uninstall org.sharix.open.test.customer
```

Application ID должен соответствовать последнему применённому профилю.

### Физическое Android-устройство

1. Включите Developer options и USB debugging.
2. Подключите устройство.
3. Подтвердите RSA fingerprint.
4. Проверьте устройство и запустите приложение:

```bash
adb devices
flutter devices
flutter run -d <ANDROID_DEVICE_ID>
```

## Сборка

Перед сервисной сборкой подготовьте итоговый профиль и branding:

```bash
flutter pub get
dart run tool/prepare_service_build.dart \
  profiles/testopen1_customer.yaml
flutter gen-l10n
```

Для generic demo/remote-demo вместо этого применяется
`tool/apply_profile.dart`.

### Android APK

```bash
flutter build apk --release
```

Результат:

```text
build/app/outputs/flutter-apk/app-release.apk
```

APK подходит для локальной установки и ручной проверки.

### Android App Bundle

```bash
flutter build appbundle --release
```

Результат:

```text
build/app/outputs/bundle/release/app-release.aab
```

AAB используется для публикации в Google Play. До release-сборки должны быть
настроены итоговый application ID, keystore, signing config, версия, production
backend и Firebase application.

### iOS Simulator build

```bash
flutter build ios --simulator
```

Эта сборка предназначена для симулятора и не устанавливается на физический
iPhone.

### iOS device build

```bash
flutter build ios --release
```

Требуются корректные Team, bundle ID, signing и provisioning.

### IPA

```bash
flutter build ipa --release
```

Перед экспортом проверьте:

- итоговый bundle ID;
- Team и provisioning;
- minimum iOS version;
- entitlements;
- usage descriptions;
- Push Notifications и Background Modes (генератор уже добавляет project capability/entitlements, но App ID и provisioning должны их поддерживать);
- Firebase configuration для соответствующего bundle ID;
- version и build number.

### Обычная чистая сборка

```bash
flutter clean
flutter pub get
dart run tool/prepare_service_build.dart \
  profiles/testopen1_customer.yaml
flutter gen-l10n
flutter run -d <DEVICE_ID>
```

Удаление `ios/Pods` и `ios/Podfile.lock` не является штатной операцией и
используется только при подтверждённой проблеме CocoaPods.

## Coding policy

### 1. Архитектурные границы

Направление зависимостей:

```text
presentation
  → controllers / Riverpod providers
    → repositories / service contracts
      → Dio / XMPP / Firebase / platform plugins
```

Обязательные правила:

- screen не обращается напрямую к Dio;
- screen не читает и не записывает secure storage напрямую;
- screen не создаёт XMPP, Firebase или platform client;
- repository не показывает `SnackBar`, dialog и не зависит от `BuildContext`;
- platform plugin изолируется в service или gateway;
- общая бизнес-логика не помещается в widget;
- UI получает подготовленные модели и состояния;
- циклические зависимости между features не допускаются.

### 2. Разделение по feature

Новый функционал размещается в предметной области:

```text
lib/src/<feature>/
├── data/
├── models/
└── presentation/
```

Допускается упрощённая структура, если feature мал, но назначение файла должно
оставаться однозначным.

Не следует создавать неструктурированные каталоги вроде:

```text
helpers/
misc/
utils2/
common_stuff/
```

Общий utility допустим только при наличии нескольких независимых потребителей
и понятного контракта.

### 3. Общий код и сервисные различия

Изменение общего мобильного модуля не должно делать его пригодным только для
одного сервиса, роли или инсталляции.

Сервисные различия реализуются в следующем порядке:

1. YAML-профиль;
2. remote manifest;
3. bootstrap capabilities;
4. backend-driven schema;
5. отдельный gateway или feature package;
6. Riverpod override для отдельной реализации.

Запрещён подход:

```dart
if (serviceCode == 'assist') {
  // большая отдельная бизнес-логика
}
```

Проверка service capability допустима, если capability является частью
опубликованного контракта и не кодирует скрытую таблицу исключений.

### 4. Backend-driven поведение

Backend определяет:

- статусы заказов;
- допустимые переходы;
- `available_actions`;
- доступные услуги и предложения;
- правила оплаты;
- валидацию заказа;
- права пользователя.

Клиент не воспроизводит матрицу статусов:

```dart
// Неверно: клиент кодирует серверное правило.
if (order.status == 212) {
  showStartButton = true;
}
```

Используется серверное действие:

```dart
showStartButton = order.availableActions.contains(OrderAction.start);
```

После XMPP или push-события приложение повторно читает актуальное состояние из
REST. Исключение — live-location, которая нужна в реальном времени и хранится в
памяти клиента.

### 5. REST, XMPP и push

- REST — каталог, пользователи, заказы, статусы, действия, оплата, рейтинг и
  constructor;
- XMPP — сообщения, live-location и компактные `order.*` события;
- push — уведомление и deep link для неактивного приложения;
- secure storage — API token, XMPP password и installation ID;
- build profile — возможности бинарника и адреса инфраструктуры.

Push payload и XMPP event не считаются полным бизнес-состоянием заказа.

### 6. API URL и trailing slash

Endpoint должен совпадать с backend contract, включая завершающий `/`:

```text
POST /my/api/v1/auth/login/
```

Нельзя автоматически удалять trailing slash при сборке URL. Django с
`APPEND_SLASH=True` не может безопасно перенаправить POST с сохранением body.

URL формируется централизованно в network/config layer. Widget не объединяет
base URL и path вручную.

### 7. Payload и сериализация

- используются канонические имена полей backend;
- несколько синонимов одного поля отправляются только в явно ограниченный
  период совместимости;
- enum и status-коды преобразуются централизованно;
- JSON формируется в models или repositories, а не в widget;
- `dynamic` допускается на границе внешнего JSON;
- после parsing данные должны иметь типизированную форму;
- неизвестное серверное значение не должно аварийно завершать приложение;
- денежные значения не следует хранить в `double`, если backend предоставляет
  decimal string или minor units.

### 8. Обработка ошибок

Пользователю не показываются:

- `DioException`;
- stack trace;
- HTML Django Debug;
- сырой JSON;
- внутренние URL и пути сервера;
- техническое описание HTTP-библиотеки.

Приоритет извлечения сообщения из ответа:

1. `errors`;
2. `detail`;
3. `message`;
4. локализованное сообщение по HTTP-коду;
5. нейтральная ошибка соединения.

Техническая причина остаётся в debug log. Пользовательское сообщение должно
объяснять, что можно исправить или повторить.

### 9. Сетевое логирование

Допустимый debug log:

```text
[HTTP] GET /orders/
[HTTP] 200 GET /orders/ duration=430ms
```

Нельзя логировать:

- пароль;
- access token и refresh token;
- XMPP password;
- cookies;
- банковские данные;
- полные персональные данные;
- содержимое secure storage;
- authentication payload.

В release-сборке подробное HTTP/XMPP-логирование должно быть выключено либо
жёстко ограничено безопасными метаданными.

### 10. State management

Проект использует Riverpod.

- зависимости получают через providers;
- repository создаются в provider layer;
- screen не создаёт глобальный singleton вручную;
- side effect не запускается из `build()`;
- `ref.watch` используется для декларативного состояния;
- `ref.read` — для единичной команды;
- `ref.listen` — для UI-реакции на изменение;
- после мутации инвалидируется только необходимый provider;
- глобальные mutable variables не используются;
- состояние сессии имеет один источник истины.

### 11. Асинхронность

- после `await` перед использованием `BuildContext` проверяется `mounted`;
- запрос не должен повторно запускаться из-за перестроения widget;
- кнопка блокируется на время отправки формы;
- повторное нажатие не должно создавать дубликаты;
- длительная операция имеет явный loading state;
- loading, empty и error являются разными состояниями;
- сетевые запросы имеют timeout из профиля;
- stream/subscription закрывается через `dispose` или lifecycle provider;
- ошибки фоновой операции не должны теряться без лога или UI-сигнала.

### 12. UI и адаптивность

Интерфейс должен работать с длинными названиями услуг, тарифов, компаний и
пользователей.

- внутри `Row` используются `Expanded` или `Flexible`;
- dropdown с длинными значениями использует `isExpanded: true`;
- длинный текст ограничивается через `maxLines` и `TextOverflow.ellipsis`;
- fixed width применяется только при обоснованной геометрии;
- экран корректно работает при появлении клавиатуры;
- используется `SafeArea`, где контент может пересечь системную область;
- интерактивная область элемента должна быть достаточной для touch;
- цвет не является единственным способом передать состояние;
- ошибка формы показывается около поля либо единым понятным сообщением;
- RenderFlex overflow считается дефектом, а не косметическим предупреждением;
- проверяются компактный и крупный экран, portrait и увеличенный системный
  размер текста.

### 12.1. Брендинг и визуальные стили

- единственный источник runtime-цветов сервиса — mobile manifest;
- YAML branding используется как fallback, а не как копия серверных настроек;
- системные имя и иконка являются build-time артефактами;
- новый экран использует общий `ThemeData` и `ColorScheme`;
- жёстко заданный цвет допустим только как предметный цвет данных, если он не
  является цветом бренда;
- общий логотип выводится через `ServiceLogo`;
- feature не скачивает и не кеширует логотип самостоятельно;
- generated branding files не редактируются вручную;
- изменение manifest contract согласуется с backend facade и сохраняет fallback
  для старого кеша;
- remote-demo не пытается менять системное имя или иконку после выбора сервера.

### 13. Локализация

- пользовательские строки Flutter UI хранятся в `lib/l10n/*.arb`;
- строка не используется как программный идентификатор;
- ключ локализации получает предметное имя;
- русский является основной локалью проекта;
- штатные экраны должны иметь английский вариант;
- usage descriptions могут генерироваться из профиля или отдельного блока
  native localization;
- после изменения ARB выполняется:

```bash
flutter gen-l10n
```

### 14. Native permissions

Применяется принцип минимальных разрешений:

- permission добавляется только при включённой функции;
- карта не означает автоматическое включение background location;
- background location включается только для сборок с реальным сценарием;
- микрофон включается только для voice messages;
- Bluetooth включается только для Bluetooth feature;
- usage description объясняет фактическую пользу для пользователя;
- iOS permission keys должны находиться на верхнем уровне root dictionary в
  `Info.plist`;
- изменение permission проверяется после полной переустановки приложения;
- native capability в Xcode должна соответствовать профилю и поведению кода.

### 15. Безопасность

- токены и пароли хранятся только в secure storage;
- запрос входа всегда выполняется анонимно, без старого `Authorization`;
- HTTP 401 при восстановлении сессии очищает локальный токен и возвращает
  пользователя на экран входа;
- переключение remote-demo сервера очищает сессию предыдущего сервера;
- секреты не хранятся в Dart constants и YAML-профилях;
- серверные API keys не включаются в приложение;
- приложение не обращается к ShariX Push Gateway с серверным ключом;
- production endpoint использует HTTPS;
- SSL verification не отключается;
- debug endpoint и mock API не включаются в production profile;
- backend message проходит безопасную обработку перед выводом;
- Firebase-файлы конкретной сборки управляются отдельно;
- signing key, provisioning profile и service credentials не коммитятся.

### 16. Generated files

Сгенерированные build-файлы:

```text
lib/generated/build_profile.g.dart
.sharix_build/
assets/images/generated_service_logo.png
android/app/src/main/res/mipmap-*/sharix_service_icon.png
ios/Runner/Assets.xcassets/ServiceAppIcon.appiconset/
```

Правила:

- файлы не редактируются вручную;
- изменение профиля вносится в `tool/apply_profile.dart`;
- изменение build-time брендинга вносится в
  `tool/prepare_service_build.dart`;
- после изменения генератора применяются representative profiles;
- `build/`, `.dart_tool/`, `.orig`, `.rej` и временные patch-файлы не
  коммитятся;
- analyzer не должен проверять производные исходники внутри `build/`.

Рекомендуемое исключение в `analysis_options.yaml`:

```yaml
analyzer:
  exclude:
    - build/**
    - .dart_tool/**
    - lib/generated/**
```

### 17. Форматирование и lint

Проект использует `flutter_lints` и дополнительные правила из
`analysis_options.yaml`.

После Dart-изменения:

```bash
dart format <изменённые-файлы>
flutter analyze
```

Правила:

- код проходит `dart format`;
- новые analyzer errors не допускаются;
- warnings в затронутом коде исправляются;
- массовое подавление lint запрещено;
- `// ignore:` применяется только при обосновании;
- `print()` не используется в production-коде;
- несвязанные файлы не форматируются вместе с небольшой правкой.

### 18. Зависимости

- новая зависимость добавляется только при необходимости;
- сначала проверяется возможность использовать существующую зависимость;
- platform plugin должен поддерживать Android и iOS либо иметь безопасную
  абстракцию;
- прямое использование внешнего SDK в нескольких presentation modules
  заменяется gateway;
- major update зависимости выполняется отдельной логической операцией;
- `pubspec.lock` хранится в Git, поскольку репозиторий является приложением;
- `flutter pub upgrade --major-versions` не смешивается с feature-патчем.

### 19. Комментарии и документация

- комментарий объясняет причину или ограничение, а не повторяет код;
- публичный нестандартный контракт документируется;
- при изменении профиля, endpoint или release-процесса обновляется README или
  соответствующий файл `docs/`;
- временный workaround содержит условие удаления или ссылку на причину;
- устаревшие инструкции удаляются вместе с изменением поведения.

## Backend

Основной API:

```text
/dbsynce/api/v1/
```

Авторизация:

```text
POST /my/api/v1/auth/login/
POST /my/api/v1/auth/logout/
```

Mobile API начинается с:

```text
/dbsynce/api/v1/mobile/
```

Основные группы facade:

```text
manifest, bootstrap, installations
catalog, orders, legal
provider/offers, provider/availability, provider/earnings
payments, map, resources, geocoding
```

Flutter не импортирует и не вызывает внутренние API `payments`,
`sharix_legal` или `sharix_service_constructor`. Наличие опционального модуля
определяется backend; его отключение должно давать `available: false` или
отсутствие feature, а не аварийное завершение приложения.

Полный перечень endpoint приведён в `docs/BACKEND_CONTRACT.md`.

## Экран «Поддержка»

Экран получает список разрешённых бесед только через стабильный endpoint:

```text
GET /dbsynce/api/v1/mobile/support/conversations/
```

Backend объединяет MUC/Sub-комнаты, активные комнаты пользователя, комнаты
заказов и XMPP roster. Flutter использует JID из ответа, подключается к XMPP от
имени текущего пользователя, запрашивает MAM-историю и открывает единый диалог
для MUC и one-to-one сообщений. Административный ejabberd API из приложения не
вызывается.

## XMPP

JID пользователя:

```text
<bootstrap.user.username>@<xmpp.domain>
```

Пользовательские комнаты заказа возвращает
`GET /dbsynce/api/v1/mobile/support/conversations/`. Flutter не вычисляет их
доступность по локальной роли. Возможные типы:

```text
order_<service_code>_<order_id>_client_provider
order_<service_code>_<order_id>_receiver_provider
order_<service_code>_<order_id>_provider_support
order_<service_code>_<order_id>_support
```

Если клиент и получатель совпадают, отдельная `receiver_provider` отсутствует.
Техническая `events`-комната не показывается среди чатов: события из неё
приходят через MUC/Sub, без обычного join и без MAM. Техническая
`order_location` используется только для live-location и также не отображается
как чат.

При `order.provider.active` приложение перечитывает заказ через REST. Если REST
подтверждает `PRE_START`/другой активный provider-status и текущего исполнителя,
интерфейс немедленно переключается в полноэкранный режим этого заказа.

Текущий XMPP-адаптер требует проверки на production-конфигурации ejabberd:
подключение, MUC, MAM, восстановление соединения, HTTP Upload и несколько
устройств.

## Push

Для реальных Android/iOS-сборок нужны собственные Firebase-конфигурации.
FCM-токен регистрируется через авторизованный Open backend. Приложение не
обращается к Push Gateway с серверным ключом.

Файлы конкретной сборки:

```text
android/app/google-services.json
ios/Runner/GoogleService-Info.plist
```

Они исключены из Git. YAML-поля Firebase не заменяют нативную настройку
Firebase для background handler.

## Bluetooth и голосовые сообщения

В проекте предусмотрены интерфейсы расширения:

```text
lib/src/bluetooth/bluetooth_gateway.dart
lib/src/audio/audio_message_gateway.dart
```

Конкретный Bluetooth-протокол и запись/HTTP Upload аудио подключаются отдельными
feature-пакетами. Эти реализации не должны попадать в сборки, которым функции
не нужны.

## Проверки

### Быстрая проверка после обычной Dart-правки

```bash
dart format <изменённые-файлы>
flutter analyze
```

### После изменения профиля или генератора

Применяются representative profiles:

```bash
dart run tool/apply_profile.dart profiles/demo_customer.yaml
dart run tool/apply_profile.dart profiles/remote_demo_unified.yaml
dart run tool/prepare_service_build.dart \
  profiles/testopen1_unified.yaml
flutter analyze
```

Последним оставьте профиль, с которым продолжаете запуск или сборку. После
`prepare_service_build.dart` не запускайте `apply_profile.dart`, если следующая
операция должна сохранить сервисные имя и иконку.

### Полная проверка

```bash
./tool/check.sh
```

При наличии Flutter SDK выполняются:

```text
python3 tool/verify_source.py
flutter pub get
flutter gen-l10n
flutter analyze
flutter test
```

Без Flutter SDK выполняется структурная проверка исходников и профилей.

Финальный Stage-15 closeout имеет отдельную проверку:

```bash
./tool/check_acceptance.sh
```

Она требует Flutter SDK, проверяет server-driven language capability, ARB parity,
Stage-15 targeted regressions, затем выполняет полный `flutter analyze` и
`flutter test`. Для предварительного source-only прохода используется
`--source-only`; stale `.orig/.rej/.DS_Store` удаляются только явным
`--cleanup-artifacts`.

Тестовые изменения оформляются отдельной логической операцией. Рабочий патч не
должен содержать несвязанные тесты, массовую переработку test fixtures или
изменение test infrastructure без отдельной задачи.

## Патчи и Git

### Политика патчей

- одна логическая операция — один патч;
- патч применяется от корня репозитория;
- перед применением выполняется `--dry-run`;
- feature, dependency update и рефакторинг не смешиваются;
- не добавляются несвязанные форматирующие изменения;
- указываются полный путь и назначение изменяемых файлов;
- native config сопровождается инструкцией полного перезапуска;
- тестовые файлы не изменяются без отдельного запроса;
- после применения выполняются минимальные проверки для затронутого слоя.

Пример применения патча из `Downloads` на macOS:

```bash
cd ~/Documents/Development/sharix-mobile-flutter

patch --dry-run -p1 \
  < "$HOME/Downloads/<patch-name>.patch"

patch -p1 \
  < "$HOME/Downloads/<patch-name>.patch"
```

После Dart-правки:

```bash
dart format <изменённые-файлы>
flutter analyze
```

### Git policy

- основная ветка должна оставаться собираемой;
- commit содержит одну логическую правку;
- `git add .` не используется для точечного изменения;
- перед commit проверяются:

```bash
git status
git diff --check
git diff
```

Не коммитятся:

- `.env` и локальные секреты;
- signing keys и keystore;
- provisioning profiles;
- серверные Firebase credentials;
- `build/` и `.dart_tool/`;
- `.DS_Store`;
- `.orig` и `.rej`;
- временные patch-файлы;
- debug logs.

## Версионирование и release

Версия задаётся в `pubspec.yaml`:

```yaml
version: 0.1.0+1
```

- `0.1.0` — пользовательская версия;
- `1` — build number.

Рекомендуемая политика:

- patch — исправление без изменения публичного контракта;
- minor — новая обратно совместимая функция;
- major — несовместимое изменение;
- build number увеличивается для каждой публикуемой сборки;
- каждая сборка связывается с конкретным commit и YAML-профилем;
- customer/provider/unified приложения могут иметь отдельные release cycles.

### Release checklist

Общая часть:

```text
[ ] Для service build выполнен prepare_service_build.dart
[ ] Проверены системные название, логотип и иконка
[ ] Указан production backend
[ ] development.mock_api выключен
[ ] log_http и log_xmpp выключены или безопасно ограничены
[ ] Application ID и bundle ID правильные
[ ] Версия и build number увеличены
[ ] Firebase соответствует итоговым идентификаторам
[ ] Проверены permissions и usage descriptions
[ ] flutter analyze не содержит ошибок
[ ] Выполнен smoke test авторизации
[ ] Выполнен smoke test основной роли
[ ] Проверена обработка backend errors
[ ] Проверены длинные названия и компактный экран
```

Android:

```text
[ ] Настроен release keystore
[ ] Проверен signing config
[ ] Собран AAB
[ ] Проверены minSdk/targetSdk
[ ] Проверена политика location permissions
```

iOS:

```text
[ ] Настроены Team и provisioning
[ ] Проверены entitlements
[ ] Проверены usage descriptions
[ ] Проверены Background Modes
[ ] Собран archive/IPA
[ ] Выполнена проверка на физическом устройстве
```

## Диагностика

### `flutter analyze` проверяет Firebase внутри `build/ios`

Симптомы:

```text
build/ios/SourcePackages/firebase_messaging-.../example/...
build/ios/SourcePackages/firebase_messaging-.../test/...
```

Это производные исходники Swift Package Manager, а не код приложения.
Исключите build directories:

```yaml
analyzer:
  exclude:
    - build/**
    - .dart_tool/**
    - lib/generated/**
```

Затем:

```bash
flutter clean
flutter pub get
flutter analyze
```

### iOS Simulator не найден

```bash
open -a Simulator
flutter devices
```

Если устройства по-прежнему нет:

```bash
xcrun simctl list devices available
flutter doctor -v
```

Проверьте установленный iOS Simulator Runtime в Xcode.

### Django сообщает об отсутствующем trailing slash

Неверный URL:

```text
/my/api/v1/auth/login
```

Правильный URL:

```text
/my/api/v1/auth/login/
```

Исправляется сборка URL в мобильном клиенте, а не отключение `APPEND_SLASH` на
сервере.

### iOS не видит описание permission

Проверка:

```bash
plutil -lint ios/Runner/Info.plist

/usr/libexec/PlistBuddy \
  -c "Print :NSLocationWhenInUseUsageDescription" \
  ios/Runner/Info.plist
```

Ключ должен находиться на верхнем уровне root dictionary. После изменения
`Info.plist` приложение полностью пересобирается и переустанавливается.

### `RenderFlex overflow`

Проверяются:

- `Expanded` и `Flexible`;
- `isExpanded: true` у dropdown;
- `maxLines`;
- `TextOverflow.ellipsis`;
- отсутствие необоснованной fixed width.

### Backend вернул HTTP 400

HTTP 400 означает ошибку запроса или бизнес-валидации. Клиент должен разобрать
response body и проверить поля:

```text
errors
detail
message
```

Пользователю показывается серверное сообщение в безопасной форме, а не общий
текст `DioException`.

### Изменение permission не вступило в силу

Hot reload и hot restart не обновляют native configuration. Выполните:

```bash
q
flutter clean
flutter pub get
dart run tool/apply_profile.dart profiles/<profile>.yaml
flutter run -d <DEVICE_ID>
```

При повторной проверке permission prompt удалите приложение с устройства или
симулятора.

### CocoaPods

Обычная последовательность:

```bash
flutter clean
flutter pub get
cd ios
pod install
cd ..
flutter run -d <IOS_DEVICE_ID>
```

Удаление `Podfile.lock` допустимо только при диагностированной несовместимости,
поскольку lock-файл обеспечивает воспроизводимость зависимостей.

### Название или иконка сервиса не попали в сборку

Проверьте порядок команд:

```bash
dart run tool/prepare_service_build.dart \
  profiles/testopen1_customer.yaml
flutter run -d <DEVICE_ID>
```

`apply_profile.dart` после подготовки запускать нельзя. Он возвращает generic
название и стандартный AppIcon из YAML.

Проверка iOS:

```bash
/usr/libexec/PlistBuddy \
  -c 'Print :CFBundleDisplayName' \
  ios/Runner/Info.plist

grep -n 'ASSETCATALOG_COMPILER_APPICON_NAME' \
  ios/Runner.xcodeproj/project.pbxproj | sort -u
```

При проверке уже установленной iOS-сборки удалите приложение из симулятора,
чтобы исключить кеш старой иконки.

### Сохранённый токен даёт HTTP 401

iOS Keychain может сохранять secure storage после переустановки приложения.
Клиент должен получить 401 только при первой попытке восстановления, удалить
токен и показать экран входа. Новый `POST /auth/login/` отправляется без
`Authorization`.

Ожидаемый лог после повторного входа:

```text
POST .../auth/login/                         200
GET  .../dbsynce/api/v1/mobile/bootstrap/   200
```

Если login продолжает возвращать 401, проверяется текущий bundle ID, выбранный
сервер remote-demo и фактический response body backend.

## Известные ограничения

- XMPP-адаптер требует интеграционной проверки на production ejabberd;
- MAM, reconnection, HTTP Upload и несколько устройств требуют отдельного
  сценария проверки;
- voice messages представлены интерфейсом расширения;
- Bluetooth-протокол подключается отдельным feature package;
- реальные push-сборки требуют native Firebase configuration;
- demo API не проверяет реальный backend contract;
- remote-demo не меняет системное название и иконку после выбора сервера;
- background location требует отдельной проверки правил публикации платформ;
- web и desktop не являются текущими целевыми платформами.

## Дополнительная документация

- [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md) — слои, topology, источники
  истины и forkability;
- [`docs/BACKEND_CONTRACT.md`](docs/BACKEND_CONTRACT.md) — endpoint Open backend;
- [`docs/BUILD_PROFILES.md`](docs/BUILD_PROFILES.md) — состав и применение
  профилей;
- [`docs/PLATFORM_SETUP.md`](docs/PLATFORM_SETUP.md) — Android/iOS shell,
  Firebase, permissions и platform setup.


## Tariff location policy and order maps

Provider-offer creation treats tariff `location_type` as locked when supplied by the server. Order details display planned and actual control points on an embedded map and retain the full-screen map action.

## Live геолокация заказа

При включённой сервером возможности `order_location` клиентское, исполнительское
и объединённое приложения используют одну техническую XMPP-комнату
`order_location` назначенного заказа. Комната не отображается среди чатов
поддержки. Координаты передаются напрямую между участниками заказа и не
записываются backend на этом этапе.

Для динамического тарифа исполнитель начинает передачу в `PRE_START`
автоматически. До заданного сервером окна точности приложение отправляет только
огрублённую координату и радиус. В точном окне, срочном заказе и `PROCESS`
передаётся точная координата. Исполнитель, клиент и отдельный получатель могут
независимо выключить передачу своей позиции в карточке активного заказа.
Координаты не проходят через REST API; во время активной передачи приложение
раз в 30 секунд перечитывает только состояние заказа, чтобы гарантированно
остановить поток после выхода из активного lifecycle.

### GPX-трек динамического заказа

Когда manifest включает `order_location.track.enabled`, приложение исполнителя
собирает точные точки активного динамического заказа в локальный журнал,
формирует полный GPX и периодически заменяет одно вложение тикета через endpoint
`provider-track`. Запись трека не зависит от переключателя показа позиции клиенту:
этот переключатель управляет только XMPP-трансляцией другим участникам.
Приблизительные точки, а также геолокация клиента и получателя в GPX не попадают.
После подтверждённой финальной загрузки локальные файлы удаляются; неудачная
финальная отправка помечается `final.pending` и повторяется при следующем
авторизованном запуске.

## Mobile Notification Center and attention signals

Authenticated builds with XMPP expose a first-level `Уведомления` screen. It reads structured notification v1 messages from the existing live XMPP stream and MAM, deduplicates them by `notification_id`, and keeps only a bounded local cache plus local read/unread markers. Structured notification messages are filtered from ordinary Support/Chat presentation.

The profile contains `Настройки приложения` for active-order attention: sound, vibration, or no signal. Full-screen provider offers use a repeating attention signal; other handler action requests use a short signal. These preferences are device-local and do not change backend workflow or notification delivery.

Active-order progression actions are rendered as prominent buttons. Cancellation/destructive actions are separated visually and require confirmation. Planned order times do not create client-side permission or reminders: timed prompts come from the handler protocol, while server-provided `start`/`finish` actions remain independently usable.

### Stage 7.6 — Additional Spending

Order creation and order details expose the server-owned Additional Spending
policy. Providers can create DRAFT expenses from an Order or from a Stage only
when the exact server action `additional_purchase.create` is present, then add
JPEG/PNG/PDF proof from camera, image library or file picker and confirm only
when the purchase DTO exposes the corresponding action. Clients see confirmed
expenses, proofs and server totals. Mobile does not calculate spending limits,
processing fees or provider reimbursement locally.

## Stage 12.7 Open terminology

For Open servers the mobile manifest may include a normalized `terminology` snapshot. The app keeps it as part of the existing per-server manifest cache and resolves governed UI nouns through ARB-backed semantic helpers. A server without the field behaves exactly as before and uses canonical localized forms. Platform does not supply or administer this profile.

## Stage 12.8 closeout and local patch workflow

Flutter is a local repository. Stage patches are applied from the local checkout (currently `/Users/mex3/Documents/Development/sharix-mobile-flutter`) and the patch file is read from `~/Downloads/`, not `/tmp/`:

```bash
cd /Users/mex3/Documents/Development/sharix-mobile-flutter
patch --dry-run --batch -p1 < "$HOME/Downloads/<patch-name>.patch"
patch --batch -p1 < "$HOME/Downloads/<patch-name>.patch"
```

Stage 12 closeout is then run locally with `bash tool/check_stage12_acceptance.sh`. It regenerates localization, verifies formatting of the governed Stage 12 presentation files, runs `flutter analyze`, and runs the complete Flutter test suite. The terminology regression in the existing `menu_policy_test.dart` proves that aliases stay scoped to the current server manifest and that missing/empty forms use the canonical ARB fallback.

### Active-order concurrency

Provider UI consumes the backend `policy.active_order_concurrency` projection. The historical full-screen exclusive active-order mode is retained when the Service disallows multiple active Orders; when the Service allows them, the client remains navigable and continues to show server-permitted provider offers instead of imposing its own global single-active rule.
