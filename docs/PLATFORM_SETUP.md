# Platform setup

## Создание Android/iOS shell

```bash
./tool/bootstrap.sh profiles/demo_unified.yaml
```

Скрипт не перезаписывает Flutter-исходники проекта: стандартный shell создаётся во временной директории, после чего копируются только `android/`, `ios/` и `.metadata`.

## Android

Профиль автоматически добавляет разрешения для включённых функций. Для Android push заполните секцию `firebase` итогового профиля. Генератор создаёт Android string resources для нативного Firebase Messaging SDK; FlutterFire и `google-services.json` не используются.

Для background location Android использует foreground notification. Постоянный трекинг запускается только при активном заказе в состоянии выполнения.

## iOS

Профиль добавляет usage descriptions, `UIBackgroundModes`, `Runner.entitlements` с APNs entitlement и метаданные Xcode capabilities Push Notifications/Background Modes. iOS получает APNs token напрямую, без Firebase. Проверьте signing/provisioning для итогового bundle ID; после изменения capabilities App ID provisioning profiles требуется обновить.

Для background location генератор включает режимы `location` и `remote-notification`. Фактический трекинг запускается только при активном заказе исполнителя и разрешённой сервером функции. Описание использования должно соответствовать этому сценарию при публикации.

## Bluetooth

`features.bluetooth: true` добавляет платформенные разрешения и background mode iOS. Конкретный plugin и протокол устройства подключаются отдельно.

## Push providers

Для Android каждой опубликованной сборке требуется Firebase Android application
record, соответствующий `android_application_id`. Его открытые идентификаторы
указываются в секции `firebase` YAML-профиля.

Для iOS Firebase application record не нужен. В ShariX Push Gateway настройте
прямой APNs variant с `topic`, равным Bundle ID, и APNs authentication key `.p8`.
Один APNs key команды Apple может обслуживать все три приложения.
