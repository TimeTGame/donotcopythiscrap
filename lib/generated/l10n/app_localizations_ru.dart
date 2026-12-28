// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Russian (`ru`).
class AppLocalizationsRu extends AppLocalizations {
  AppLocalizationsRu([String locale = 'ru']) : super(locale);

  @override
  String get appName => 'ShariX';

  @override
  String get login => 'Войти';

  @override
  String get logout => 'Выйти';

  @override
  String get orderChatsTitle => 'Чаты заказа';

  @override
  String get orderChatsEmpty =>
      'Для этого заказа пока нет подготовленных пользовательских чатов.';

  @override
  String orderChatNotReady(String roomType) {
    return 'Чат заказа «$roomType» пока не подготовлен сервером.';
  }

  @override
  String get orderActionAwaitingHandler =>
      'Обработчик ещё не запросил это действие. Дождитесь обновления заказа и повторите.';

  @override
  String get avatarUpdated => 'Фото профиля обновлено.';

  @override
  String get providerGapMixedTooltip =>
      'Для активных предложений заданы разные значения Gap.';

  @override
  String get legalLinkOpenFailed =>
      'Не удалось открыть ссылку во внешнем браузере.';

  @override
  String get invalidOrderNumber =>
      'Неверный номер заказа. Откройте заказ заново из списка.';

  @override
  String get backToHome => 'На главную';

  @override
  String get orderActionAccept => 'Принять';

  @override
  String get orderActionPrepare => 'Перейти к подготовке';

  @override
  String get orderActionStart => 'Приступить';

  @override
  String get orderActionFinish => 'Завершить';

  @override
  String get orderActionDecline => 'Отклонить';

  @override
  String get orderActionForceMajeure => 'Сообщить о проблеме';

  @override
  String get orderActionCancel => 'Отменить';

  @override
  String get orderActionBook => 'Разместить';

  @override
  String get orderActionTake => 'Взять заказ';

  @override
  String get orderActionConfirm => 'Подтвердить';

  @override
  String get orderActualFinish => 'Фактическое завершение';

  @override
  String get ratingDialogTitle => 'Оценка заказа';

  @override
  String get ratingCommentLabel => 'Комментарий';

  @override
  String get ratingCancel => 'Отмена';

  @override
  String get ratingSubmit => 'Отправить';

  @override
  String get ratingSubmitted => 'Оценка отправлена.';

  @override
  String get ratingOptionsUnavailable =>
      'Сервер не вернул варианты оценки. Обновите заказ и повторите.';

  @override
  String serverErrorStatus(int statusCode) {
    return 'Не удалось загрузить данные: ошибка сервера $statusCode.';
  }

  @override
  String get orderPaymentActionRequiredTitle => 'Требуется действие по оплате';

  @override
  String get orderBindCardRequiredMessage =>
      'Для продолжения заказа привяжите банковскую карту. После успешной привязки заказ продолжится автоматически.';

  @override
  String get orderBindCardButton => 'Привязать карту';

  @override
  String get orderWaitingClientActionMessage =>
      'Ожидается необходимое действие клиента для продолжения заказа.';

  @override
  String get notificationsTitle => 'Уведомления';

  @override
  String get notificationsReadAll => 'Прочитать все';

  @override
  String notificationsUnreadCount(int count) {
    return '$count непрочитанных';
  }

  @override
  String get notificationsAll => 'Все';

  @override
  String get notificationsUnread => 'Непрочитанные';

  @override
  String get notificationsNoneUnread => 'Непрочитанных уведомлений нет.';

  @override
  String get notificationsNone => 'Уведомлений пока нет.';

  @override
  String get notificationsXmppConnected => 'XMPP подключён';

  @override
  String get notificationsXmppConnecting => 'XMPP подключается';

  @override
  String get notificationsXmppDisconnected => 'XMPP не подключён';

  @override
  String get appSettingsTitle => 'Настройки приложения';

  @override
  String get appSettingsNotificationsSubtitle => 'Тема, язык, звук и вибрация';

  @override
  String get appSettingsAppearanceTitle => 'Оформление';

  @override
  String get appSettingsAppearanceDescription =>
      'Светлая и тёмная темы используют цвета, присланные текущим сервисом.';

  @override
  String get appSettingsLanguageTitle => 'Язык';

  @override
  String get appSettingsLanguageDescription =>
      'Можно использовать язык, заданный Сервисом, или выбрать язык приложения вручную.';

  @override
  String get languageServiceDefault => 'Язык Сервиса';

  @override
  String get languageRussian => 'Русский';

  @override
  String get languageEnglish => 'English';

  @override
  String get themeSystem => 'Как в системе';

  @override
  String get themeLight => 'Светлая';

  @override
  String get themeDark => 'Тёмная';

  @override
  String get appSettingsAttentionTitle => 'Сигналы действий по заказу';

  @override
  String get appSettingsAttentionDescription =>
      'Сигнал используется для действий по активному заказу. Предложение принять заказ получает более длительный повторяющийся сигнал, остальные напоминания — короткий.';

  @override
  String get attentionSound => 'Звук';

  @override
  String get attentionVibration => 'Вибрация';

  @override
  String get attentionOff => 'Без сигнала';

  @override
  String get editUserData => 'Изменить пользовательские данные';

  @override
  String get editUserDataSubtitle => 'Открыть личный кабинет сервиса';

  @override
  String get accountOpenFailed => 'Не удалось открыть личный кабинет.';

  @override
  String get orderActionConfirmTitle => 'Подтвердите действие';

  @override
  String orderActionConfirmMessage(String action, int orderId) {
    return '$action для заказа №$orderId? Отменить это действие после отправки может быть невозможно.';
  }

  @override
  String get orderActionConfirmCancel => 'Не выполнять';

  @override
  String get orderActionsTitle => 'Действия по заказу';

  @override
  String get notificationsRefresh => 'Обновить';

  @override
  String get notificationsLoadFailed =>
      'Не удалось загрузить историю уведомлений. Проверьте подключение XMPP.';

  @override
  String get orderExecutionTitle => 'Ход исполнения';

  @override
  String get orderExecutionOpen => 'Этапы исполнения';

  @override
  String get orderExecutionModeFixed => 'Фиксированный план';

  @override
  String get orderExecutionModeCatalog => 'Каталог этапов';

  @override
  String get orderExecutionModeDynamic => 'Динамический план';

  @override
  String get orderExecutionInitialTitle => 'Этапы исполнения';

  @override
  String get orderExecutionInitialConfigurableReorderHelp =>
      'Выберите начальные этапы и их порядок. Итоговый набор проверяет сервер.';

  @override
  String get orderExecutionInitialConfigurableHelp =>
      'Выберите начальные этапы из разрешённых сервером.';

  @override
  String get orderExecutionInitialServerControlledHelp =>
      'Начальные этапы для этой услуги определяет сервер.';

  @override
  String get orderExecutionUnavailable =>
      'Политика этапов настроена, но сейчас недоступна.';

  @override
  String get orderExecutionInitialEmpty => 'Начальные этапы не выбраны.';

  @override
  String get orderExecutionAddCustomStage => 'Свободный этап';

  @override
  String get orderExecutionCustomDialogTitle => 'Добавить свободный этап';

  @override
  String get orderExecutionCustomTitle => 'Название этапа';

  @override
  String get orderExecutionCustomDescription => 'Описание';

  @override
  String get orderExecutionBlocksCompletion => 'Блокирует завершение заказа';

  @override
  String get orderExecutionCancel => 'Отмена';

  @override
  String get orderExecutionAdd => 'Добавить';

  @override
  String get orderExecutionRequiredStage => 'Обязательный этап';

  @override
  String get orderExecutionMoveUp => 'Поднять выше';

  @override
  String get orderExecutionMoveDown => 'Опустить ниже';

  @override
  String get orderExecutionRemove => 'Удалить';

  @override
  String get orderExecutionNotConfigured =>
      'Для этого заказа этапы исполнения не настроены.';

  @override
  String get orderExecutionNotInitialized =>
      'Пространство этапов ещё не инициализировано. Обновите экран после полного создания заказа.';

  @override
  String get orderExecutionNoStages => 'Доступных этапов исполнения пока нет.';

  @override
  String get orderExecutionRefresh => 'Обновить';

  @override
  String get orderExecutionCompletionAllowed =>
      'Заказ можно завершать, когда это разрешает его жизненный цикл.';

  @override
  String get orderExecutionCompletionBlocked =>
      'Завершение заказа блокируют невыполненные обязательные этапы.';

  @override
  String get orderExecutionStatusPending => 'В работе';

  @override
  String get orderExecutionStatusCompleted => 'Выполнен';

  @override
  String get orderExecutionChecklist => 'Чек-лист';

  @override
  String get orderExecutionComplete => 'Выполнить этап';

  @override
  String get orderExecutionReopen => 'Вернуть этап';

  @override
  String get orderExecutionSetBlocking => 'Изменить блокировку завершения';

  @override
  String get orderExecutionComment => 'Комментарий';

  @override
  String get orderExecutionCommentHint => 'Комментарий к этому этапу';

  @override
  String get orderExecutionAddComment => 'Добавить комментарий';

  @override
  String get orderExecutionChecklistComplete => 'Выполнить';

  @override
  String get orderExecutionChecklistReopen => 'Вернуть';

  @override
  String get orderExecutionChecklistSkip => 'Пропустить';

  @override
  String get orderExecutionTimeline => 'История исполнения';

  @override
  String get orderExecutionAddStage => 'Добавить этап';

  @override
  String get orderExecutionPlace => 'Место этапа';

  @override
  String get orderExecutionArtifacts => 'Артефакты';

  @override
  String get orderExecutionCorrespondence => 'Корреспонденция';

  @override
  String get orderExecutionAdditionalCosts => 'Дополнительные расходы';

  @override
  String get orderApproximateLocationTitle => 'Указать адрес приблизительно';

  @override
  String get orderApproximateLocationHelp =>
      'На сервер будет отправлено описание места без точных плановых координат.';

  @override
  String get additionalSpendingTitle => 'Дополнительные расходы';

  @override
  String get additionalSpendingPolicy => 'Разрешение на расходы';

  @override
  String get additionalSpendingPurchasesAllowed =>
      'Разрешить исполнителю дополнительные покупки';

  @override
  String get additionalSpendingRelatedAllowed =>
      'Разрешить исполнителю заказывать связанные услуги';

  @override
  String get additionalSpendingUnlimited => 'Без лимита';

  @override
  String get additionalSpendingLimit => 'Лимит';

  @override
  String get additionalSpendingImpactHelp =>
      'Подтверждённые дополнительные расходы увеличивают итоговую сумму заказа согласно серверным правилам оплаты.';

  @override
  String get additionalSpendingSave => 'Сохранить';

  @override
  String get additionalSpendingEditPolicy => 'Изменить разрешение';

  @override
  String get additionalSpendingConfirmed => 'Подтверждено';

  @override
  String get additionalSpendingIncluded => 'Включено';

  @override
  String get additionalSpendingRemaining => 'Осталось';

  @override
  String get additionalSpendingNoLimit => 'Без лимита';

  @override
  String get additionalSpendingAddExpense => 'Добавить расход';

  @override
  String get additionalSpendingDraft => 'Черновик';

  @override
  String get additionalSpendingConfirmedState => 'Подтверждён';

  @override
  String get additionalSpendingPurchaseTitle => 'Название';

  @override
  String get additionalSpendingPurchaseDescription => 'Описание';

  @override
  String get additionalSpendingPurchaseAmount => 'Сумма';

  @override
  String get additionalSpendingCreateDraft => 'Сохранить черновик';

  @override
  String get additionalSpendingProofs => 'Подтверждения';

  @override
  String get additionalSpendingAddProof => 'Добавить подтверждение';

  @override
  String get additionalSpendingTakePhoto => 'Сфотографировать чек';

  @override
  String get additionalSpendingPickImage => 'Выбрать изображение';

  @override
  String get additionalSpendingPickFile => 'Выбрать файл';

  @override
  String get additionalSpendingConfirm => 'Подтвердить расход';

  @override
  String get additionalSpendingCancelDraft => 'Отменить черновик';

  @override
  String get additionalSpendingNoPurchases => 'Расходов пока нет.';

  @override
  String get additionalSpendingProofRequired =>
      'Для подтверждения расхода сначала загрузите чек или другой документ.';

  @override
  String get additionalSpendingPolicyUpdateFailed =>
      'Заказ создан, но разрешение на дополнительные расходы сохранить не удалось. Его можно настроить в карточке заказа.';

  @override
  String get additionalSpendingMainService => 'Основная услуга';

  @override
  String get additionalSpendingExpenses => 'Дополнительные расходы';

  @override
  String get additionalSpendingProcessingFee =>
      'Комиссия за обработку дополнительных расходов';

  @override
  String get additionalSpendingTotalPayable => 'Итого к оплате';

  @override
  String get additionalSpendingProviderReward =>
      'Вознаграждение за основную услугу';

  @override
  String get additionalSpendingProviderReimbursement =>
      'Возмещение подтверждённых расходов';

  @override
  String get additionalSpendingPaymentBreakdown => 'Расчёт оплаты';

  @override
  String get additionalSpendingStageExpense => 'Добавить расход к этапу';

  @override
  String get additionalSpendingRefresh => 'Обновить';

  @override
  String get additionalSpendingAllowed => 'разрешены';

  @override
  String get additionalSpendingForbidden => 'запрещены';

  @override
  String get additionalSpendingPolicyDisabled =>
      'Дополнительные расходы не разрешены.';

  @override
  String get termServiceCategorySingular => 'Категория услуги';

  @override
  String get termServiceCategoryPlural => 'Категории услуг';

  @override
  String get termServiceCategoryGenitiveSingular => 'Категории услуги';

  @override
  String get termServiceCategoryGenitivePlural => 'Категорий услуг';

  @override
  String get termTariffSingular => 'Тариф';

  @override
  String get termTariffPlural => 'Тарифы';

  @override
  String get termTariffGenitiveSingular => 'Тарифа';

  @override
  String get termTariffGenitivePlural => 'Тарифов';

  @override
  String get termExecutorSingular => 'Исполнитель';

  @override
  String get termExecutorPlural => 'Исполнители';

  @override
  String get termExecutorGenitiveSingular => 'Исполнителя';

  @override
  String get termExecutorGenitivePlural => 'Исполнителей';

  @override
  String get termClientSingular => 'Клиент';

  @override
  String get termClientPlural => 'Клиенты';

  @override
  String get termClientGenitiveSingular => 'Клиента';

  @override
  String get termClientGenitivePlural => 'Клиентов';

  @override
  String get termPartnerSingular => 'Партнёр';

  @override
  String get termPartnerPlural => 'Партнёры';

  @override
  String get termPartnerGenitiveSingular => 'Партнёра';

  @override
  String get termPartnerGenitivePlural => 'Партнёров';

  @override
  String get termCompanySingular => 'Компания';

  @override
  String get termCompanyPlural => 'Компании';

  @override
  String get termCompanyGenitiveSingular => 'Компании';

  @override
  String get termCompanyGenitivePlural => 'Компаний';

  @override
  String get termCorporateClientSingular => 'Корпоративный клиент';

  @override
  String get termCorporateClientPlural => 'Корпоративные клиенты';

  @override
  String get termCorporateClientGenitiveSingular => 'Корпоративного клиента';

  @override
  String get termCorporateClientGenitivePlural => 'Корпоративных клиентов';

  @override
  String get termServiceOfferSingular => 'Предложение услуги';

  @override
  String get termServiceOfferPlural => 'Предложения услуг';

  @override
  String get termServiceOfferGenitiveSingular => 'Предложения услуги';

  @override
  String get termServiceOfferGenitivePlural => 'Предложений услуг';

  @override
  String get termRecipientSingular => 'Получатель';

  @override
  String get termRecipientPlural => 'Получатели';

  @override
  String get termRecipientGenitiveSingular => 'Получателя';

  @override
  String get termRecipientGenitivePlural => 'Получателей';

  @override
  String get termServiceSingular => 'Сервис';

  @override
  String get termServicePlural => 'Сервисы';

  @override
  String get termServiceGenitiveSingular => 'Сервиса';

  @override
  String get termServiceGenitivePlural => 'Сервисов';

  @override
  String get termMetaserviceSingular => 'Метасервис';

  @override
  String get termMetaservicePlural => 'Метасервисы';

  @override
  String get termMetaserviceGenitiveSingular => 'Метасервиса';

  @override
  String get termMetaserviceGenitivePlural => 'Метасервисов';

  @override
  String get termResourceSingular => 'Ресурс';

  @override
  String get termResourcePlural => 'Ресурсы';

  @override
  String get termResourceGenitiveSingular => 'Ресурса';

  @override
  String get termResourceGenitivePlural => 'Ресурсов';

  @override
  String get termTariffTypeSingular => 'Тип тарификации';

  @override
  String get termTariffTypePlural => 'Типы тарификации';

  @override
  String get termTariffTypeGenitiveSingular => 'Типа тарификации';

  @override
  String get termTariffTypeGenitivePlural => 'Типов тарификации';

  @override
  String get termServiceItemSingular => 'Услуга';

  @override
  String get termServiceItemPlural => 'Услуги';

  @override
  String get termServiceItemGenitiveSingular => 'Услуги';

  @override
  String get termServiceItemGenitivePlural => 'Услуг';

  @override
  String get orderCreatePrefillCategoryMissing =>
      'Не удалось определить заданную категорию услуги.';

  @override
  String get orderCreatePrefillCategoryUnavailable =>
      'Заданная категория недоступна в текущем контексте заказа.';

  @override
  String get orderCreatePrefillTariffMissing =>
      'Не удалось определить заданный тариф.';

  @override
  String get orderCreatePrefillTariffUnavailable =>
      'Заданный тариф недоступен в текущем контексте заказа.';

  @override
  String get orderCreatePrefillProviderUnavailable =>
      'Заданный исполнитель недоступен для выбранного тарифа.';

  @override
  String get orderCreatePrefillProviderResourceMismatch =>
      'Заданный исполнитель не относится к ресурсу предложения.';

  @override
  String get orderCreatePrefillProviderRequiredForResource =>
      'Для ресурса предложения необходимо выбрать исполнителя.';

  @override
  String get orderSavedAddressMissingCoordinates =>
      'У сохранённого адреса отсутствуют координаты.';

  @override
  String get orderLocationAutoFailed =>
      'Не удалось определить геопозицию. Выберите адрес вручную.';

  @override
  String get orderLocationFailed =>
      'Не удалось получить геопозицию. Проверьте разрешение и выберите адрес вручную.';

  @override
  String get orderScheduleStartRequired =>
      'Укажите дату и время начала заказа.';

  @override
  String get orderScheduleStartPast => 'Время начала не может быть в прошлом.';

  @override
  String get orderScheduleFinishRequired =>
      'Укажите желаемое время завершения.';

  @override
  String get orderScheduleFinishAfterStart =>
      'Желаемое завершение должно быть позже начала.';

  @override
  String get orderPersonalClientProfileCreated =>
      'Личный профиль клиента создан.';

  @override
  String get orderPersonalClientCabinetOpenFailed =>
      'Не удалось открыть кабинет клиента.';

  @override
  String get orderPrefillFixMismatch =>
      'Исправьте несовместимость предзаполненных параметров.';

  @override
  String get orderRequestedDurationLabel => 'Длительность заказа';

  @override
  String get orderRequestedDurationHelp =>
      'Укажите длительность конкретного заказа в единице, заданной тарифом. Она не является количеством, ценой или договорным сроком.';

  @override
  String get orderRequestedDurationRequired => 'Укажите длительность заказа.';

  @override
  String get orderRequestedDurationInvalid =>
      'Укажите положительное число: до 7 цифр до точки и до 2 после неё.';

  @override
  String get orderRequestedDurationCalendarInteger =>
      'Месяцы и годы задаются целым числом.';

  @override
  String get orderRequestedDurationDetail => 'Запрошенная длительность';

  @override
  String get orderQuantityRequired => 'Укажите количество.';

  @override
  String get orderQuantityPrecision => 'До 9 цифр до точки и до 3 после неё.';

  @override
  String get orderQuantityPositive => 'Количество должно быть больше нуля.';

  @override
  String get orderNotDetermined => 'Не определено';

  @override
  String get orderCreateTitle => 'Новый заказ';

  @override
  String get orderPrefillLockedTitle => 'Часть данных уже задана';

  @override
  String get orderPrefillLockedHelp =>
      'Поля с замком получены из выбранного предложения или предыдущего экрана и не редактируются.';

  @override
  String get commonRetry => 'Повторить';

  @override
  String get orderTypeLabel => 'Тип заказа';

  @override
  String get orderPersonalType => 'Личный заказ';

  @override
  String get orderCorporateType => 'Корпоративный заказ';

  @override
  String get orderChooseOrganization => 'Выберите организацию';

  @override
  String orderChooseValue(String value) {
    return 'Выберите $value';
  }

  @override
  String get orderQuantityLabel => 'Количество';

  @override
  String get orderQuantityHelp => 'Количество единиц услуги';

  @override
  String get orderLockedPrefillDefault =>
      'Задано предыдущим экраном или предложением.';

  @override
  String orderLockedPrefillResource(int resourceId) {
    return 'Задано предложением · ресурс #$resourceId.';
  }

  @override
  String get orderPrefillInvalidTitle =>
      'Невозможно использовать переданные параметры';

  @override
  String get orderCheckParametersTitle => 'Проверьте параметры заказа';

  @override
  String get orderTitleLabel => 'Название заказа';

  @override
  String get orderTitleRequired => 'Укажите название';

  @override
  String get orderStartPlace => 'Место начала';

  @override
  String get orderFinishSamePlaceTitle => 'Завершение там же';

  @override
  String get orderFinishSamePlaceYes =>
      'Место завершения совпадает с местом начала.';

  @override
  String get orderFinishSamePlaceNo => 'Укажите отдельное место завершения.';

  @override
  String get orderFinishPlace => 'Место завершения';

  @override
  String get commonComment => 'Комментарий';

  @override
  String get orderPlaceAction => 'Разместить заказ';

  @override
  String get orderSaveDraftAction => 'Сохранить черновик';

  @override
  String get orderScheduleTitle => 'Время выполнения';

  @override
  String get orderScheduleNow => 'Сейчас';

  @override
  String get orderScheduleScheduled => 'На время';

  @override
  String get orderScheduleStart => 'Начало заказа';

  @override
  String get orderScheduleIncludeFinish => 'Указать желаемое завершение';

  @override
  String get orderScheduleFinishHelp =>
      'Исполнитель увидит желаемое время окончания заказа.';

  @override
  String get orderScheduleFinish => 'Желаемое завершение';

  @override
  String get orderScheduleLocked => 'Поля времени с замком нельзя изменить.';

  @override
  String get orderSchedulePickDateTime => 'Выберите дату и время';

  @override
  String orderDetailOrderService(int orderId, String serviceName) {
    return 'Заказ №$orderId • $serviceName';
  }

  @override
  String get orderDetailStartLocation => 'Начало';

  @override
  String get orderDetailFinishLocation => 'Завершение';

  @override
  String get orderDetailNotSpecified => 'Не указано';

  @override
  String get orderDetailTimeStart => 'Начало по времени';

  @override
  String get orderDetailRequestedFinish => 'Желаемое завершение';

  @override
  String get orderDetailPredictedFinish => 'Расчётное завершение';

  @override
  String get orderDetailOrganization => 'Организация';

  @override
  String get orderDetailPrice => 'Стоимость';

  @override
  String orderDetailPriceValue(String price) {
    return '$price ₽';
  }

  @override
  String get orderDetailMap => 'Карта';

  @override
  String get orderDetailChats => 'Чаты';

  @override
  String get orderDetailPay => 'Оплатить';

  @override
  String get orderDetailRate => 'Оценить';

  @override
  String get orderDetailProgress => 'Ход заказа';

  @override
  String get orderDetailTerms => 'Условия заказа';

  @override
  String get orderDetailActionRequired => 'Требуется действие';

  @override
  String get orderPaymentUrlMissing => 'Сервер не вернул ссылку для оплаты';

  @override
  String get orderLocationUnavailable => 'Геопозиция недоступна';

  @override
  String get durationUnitMinutes => 'минуты';

  @override
  String get durationUnitHours => 'часы';

  @override
  String get durationUnitDays => 'дни';

  @override
  String get durationUnitWeeks => 'недели';

  @override
  String get durationUnitMonths => 'месяцы';

  @override
  String get durationUnitYears => 'годы';

  @override
  String get orderProviderRequirementsTitle =>
      'Дополнительные требования к Исполнителю';

  @override
  String get orderProviderRequirementsHelp =>
      'Можно добавить только заранее настроенные необязательные требования к Исполнителю. Выбранные пункты становятся обязательными для этого Заказа.';

  @override
  String get orderProviderRequirementsEffectiveHelp =>
      'Итоговые требования к Исполнителю для этого Заказа: унаследованные правила и дополнения Заказа.';

  @override
  String get orderProviderRequirementOrderDelta => 'Добавлено для этого Заказа';

  @override
  String get orderProviderRequirementSatisfied => 'Выполнено';

  @override
  String get orderProviderRequirementRequired => 'Требуется';

  @override
  String get orderProviderRequirementsInherited => 'Унаследовано';

  @override
  String get orderProviderRequirementsDelta => 'Добавлено в этом Заказе';

  @override
  String get orderProviderRequirementsEffective => 'Итоговые требования';

  @override
  String get orderProviderRequirementNotEvaluated => 'Не проверено';

  @override
  String get activeOrderCompletedOffersHint =>
      'Активный заказ завершён. Проверьте доступность предложений.';

  @override
  String get supportTitle => 'Поддержка';

  @override
  String get supportTickets => 'Заявки';

  @override
  String get supportRefresh => 'Обновить';

  @override
  String get supportRooms => 'Комнаты';

  @override
  String get supportRoomsEmpty => 'Доступных комнат пока нет.';

  @override
  String get supportConversations => 'Активные беседы';

  @override
  String get supportConversationsEmpty => 'Личных бесед пока нет.';

  @override
  String get supportDiagnostics => 'Диагностика';

  @override
  String get supportDiagnosticsEmpty =>
      'События от обработчиков пока не поступали.';

  @override
  String get supportChatUnavailable => 'Поддержка через XMPP недоступна.';

  @override
  String get supportChatConnected => 'XMPP подключён';

  @override
  String get supportChatError => 'Ошибка подключения XMPP';

  @override
  String get supportChatConnecting => 'Подключение к XMPP…';

  @override
  String supportYourMessage(String message) {
    return 'Вы: $message';
  }

  @override
  String get ticketMine => 'Мои';

  @override
  String get ticketCreatedByMe => 'Созданные мной';

  @override
  String get ticketAccessible => 'Все доступные';

  @override
  String get ticketEmpty => 'В этом разделе пока нет заявок.';

  @override
  String get ticketSectionEmpty => 'Пока ничего нет.';

  @override
  String ticketNumber(int id) {
    return 'Заявка №$id';
  }

  @override
  String ticketDue(String date) {
    return 'Срок до $date';
  }

  @override
  String get ticketLoadMore => 'Загрузить ещё';

  @override
  String get ticketAttach => 'Добавить файл';

  @override
  String get ticketAttachments => 'Вложения';

  @override
  String get ticketFileTooLarge => 'Размер файла должен быть не больше 5 МБ.';

  @override
  String get ticketFileOpenFailed => 'Не удалось открыть файл.';

  @override
  String get ticketOpenFile => 'Открыть или сохранить файл';

  @override
  String get ticketPercent => 'Результат, %';

  @override
  String get ticketPercentInvalid => 'Введите число от 0 до 100.';

  @override
  String get ticketRemoveFile => 'Удалить вложение';

  @override
  String get ticketComments => 'Комментарии';

  @override
  String get ticketHistory => 'История';

  @override
  String get ticketWriteComment => 'Написать комментарий';

  @override
  String get ticketSend => 'Отправить';

  @override
  String get ticketChangeStatus => 'Изменить статус';

  @override
  String get ticketApplyStatus => 'Подтвердить';

  @override
  String get ticketVerificationResult => 'Результат проверки';

  @override
  String get ticketVerificationComment => 'Комментарий к результату';

  @override
  String get ticketNoVerificationResult => 'Результат пока не внесён.';

  @override
  String get ticketScore => 'Баллы';

  @override
  String get ticketMaxScore => 'Максимум баллов';

  @override
  String ticketScorePercent(String percent) {
    return 'Результат $percent%';
  }

  @override
  String get ticketScoreInvalid => 'Введите неотрицательное число.';

  @override
  String get ticketStatusNew => 'Новая';

  @override
  String get ticketStatusReopened => 'Открыта повторно';

  @override
  String get ticketStatusAssigned => 'Назначена';

  @override
  String get ticketStatusInProgress => 'В работе';

  @override
  String get ticketStatusDone => 'Выполнена';

  @override
  String get ticketStatusRejected => 'Отклонена';

  @override
  String get ticketStatusClosed => 'Закрыта';

  @override
  String get ticketStatusDuplicate => 'Дубликат';

  @override
  String get staffWorkspace => 'Рабочий кабинет';

  @override
  String get staffMeetings => 'Встречи';

  @override
  String get staffChecks => 'Проверки';

  @override
  String get staffNoMeetings => 'Назначенных встреч пока нет.';

  @override
  String get staffNoChecks => 'Доступных заявок на проверку пока нет.';

  @override
  String get staffMeetingsUnavailable =>
      'Модуль встреч недоступен на этом сервере.';

  @override
  String staffMeetingUntil(String date) {
    return 'До $date';
  }

  @override
  String get staffJoinMeeting => 'Открыть встречу';

  @override
  String get staffMeetingLinkFailed => 'Не удалось открыть ссылку на встречу.';

  @override
  String staffMeetingParticipant(int number) {
    return 'Участник $number';
  }

  @override
  String get staffAttendance => 'Отметить посещение';

  @override
  String get staffAttended => 'Посетил';

  @override
  String get staffNoShow => 'Не явился';

  @override
  String get staffScheduled => 'Запланирована';

  @override
  String get staffBooked => 'Записан';

  @override
  String get staffCancelled => 'Отменена';

  @override
  String get staffCompleted => 'Завершена';

  @override
  String get staffUnknownStatus => 'Статус неизвестен';
}
