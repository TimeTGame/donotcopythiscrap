# Архитектура

## Слои

```text
Presentation
  → application controllers/providers
    → repositories and service contracts
      → REST / XMPP / Firebase / platform plugins
```

UI не зависит напрямую от Dio, Firebase или конкретной Bluetooth-реализации.

## Topology

- `customer`: в бинарник включается клиентская композиция;
- `provider`: исполнительская композиция;
- `unified`: обе композиции объединяются в одном меню без режима и переключателя.

Фактическая доступность функции:

```text
включено профилем сборки
∩ разрешено remote manifest
∩ разрешено bootstrap/capabilities
∩ доступно текущему пользователю в конкретном заказе
```

Последний уровень обеспечивается `available_actions`, поэтому Flutter не воспроизводит серверную матрицу статусов.

## Источники истины

- REST — каталог, пользователи, заказы, статусы, действия, оплата, рейтинг и constructor;
- XMPP — чаты, live-location и компактные технические события;
- push — доставка уведомления и deep link при неактивном приложении;
- secure storage — API token, XMPP password и installation ID;
- build profile — возможности бинарника и адреса инфраструктуры.

## События

Техническое XMPP-событие содержит только идентификатор заказа и тип изменения. После него приложение перечитывает заказ из REST.

`order.location` является исключением: координата нужна только в реальном времени и хранится в памяти клиента, а не запрашивается обратно через REST.

## Forkability

Сервисный форк может:

1. изменить только YAML-профиль;
2. подключить отдельный feature package;
3. заменить gateway/repository через Riverpod override;
4. полностью изменить UI, сохранив backend contracts.
