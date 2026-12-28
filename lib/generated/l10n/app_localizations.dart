import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_ru.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('ru'),
  ];

  /// No description provided for @appName.
  ///
  /// In ru, this message translates to:
  /// **'ShariX'**
  String get appName;

  /// No description provided for @login.
  ///
  /// In ru, this message translates to:
  /// **'Войти'**
  String get login;

  /// No description provided for @logout.
  ///
  /// In ru, this message translates to:
  /// **'Выйти'**
  String get logout;

  /// No description provided for @orderChatsTitle.
  ///
  /// In ru, this message translates to:
  /// **'Чаты заказа'**
  String get orderChatsTitle;

  /// No description provided for @orderChatsEmpty.
  ///
  /// In ru, this message translates to:
  /// **'Для этого заказа пока нет подготовленных пользовательских чатов.'**
  String get orderChatsEmpty;

  /// No description provided for @orderChatNotReady.
  ///
  /// In ru, this message translates to:
  /// **'Чат заказа «{roomType}» пока не подготовлен сервером.'**
  String orderChatNotReady(String roomType);

  /// No description provided for @orderActionAwaitingHandler.
  ///
  /// In ru, this message translates to:
  /// **'Обработчик ещё не запросил это действие. Дождитесь обновления заказа и повторите.'**
  String get orderActionAwaitingHandler;

  /// No description provided for @avatarUpdated.
  ///
  /// In ru, this message translates to:
  /// **'Фото профиля обновлено.'**
  String get avatarUpdated;

  /// No description provided for @providerGapMixedTooltip.
  ///
  /// In ru, this message translates to:
  /// **'Для активных предложений заданы разные значения Gap.'**
  String get providerGapMixedTooltip;

  /// No description provided for @legalLinkOpenFailed.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось открыть ссылку во внешнем браузере.'**
  String get legalLinkOpenFailed;

  /// No description provided for @invalidOrderNumber.
  ///
  /// In ru, this message translates to:
  /// **'Неверный номер заказа. Откройте заказ заново из списка.'**
  String get invalidOrderNumber;

  /// No description provided for @backToHome.
  ///
  /// In ru, this message translates to:
  /// **'На главную'**
  String get backToHome;

  /// No description provided for @orderActionAccept.
  ///
  /// In ru, this message translates to:
  /// **'Принять'**
  String get orderActionAccept;

  /// No description provided for @orderActionPrepare.
  ///
  /// In ru, this message translates to:
  /// **'Перейти к подготовке'**
  String get orderActionPrepare;

  /// No description provided for @orderActionStart.
  ///
  /// In ru, this message translates to:
  /// **'Приступить'**
  String get orderActionStart;

  /// No description provided for @orderActionFinish.
  ///
  /// In ru, this message translates to:
  /// **'Завершить'**
  String get orderActionFinish;

  /// No description provided for @orderActionDecline.
  ///
  /// In ru, this message translates to:
  /// **'Отклонить'**
  String get orderActionDecline;

  /// No description provided for @orderActionForceMajeure.
  ///
  /// In ru, this message translates to:
  /// **'Сообщить о проблеме'**
  String get orderActionForceMajeure;

  /// No description provided for @orderActionCancel.
  ///
  /// In ru, this message translates to:
  /// **'Отменить'**
  String get orderActionCancel;

  /// No description provided for @orderActionBook.
  ///
  /// In ru, this message translates to:
  /// **'Разместить'**
  String get orderActionBook;

  /// No description provided for @orderActionTake.
  ///
  /// In ru, this message translates to:
  /// **'Взять заказ'**
  String get orderActionTake;

  /// No description provided for @orderActionConfirm.
  ///
  /// In ru, this message translates to:
  /// **'Подтвердить'**
  String get orderActionConfirm;

  /// No description provided for @orderActualFinish.
  ///
  /// In ru, this message translates to:
  /// **'Фактическое завершение'**
  String get orderActualFinish;

  /// No description provided for @ratingDialogTitle.
  ///
  /// In ru, this message translates to:
  /// **'Оценка заказа'**
  String get ratingDialogTitle;

  /// No description provided for @ratingCommentLabel.
  ///
  /// In ru, this message translates to:
  /// **'Комментарий'**
  String get ratingCommentLabel;

  /// No description provided for @ratingCancel.
  ///
  /// In ru, this message translates to:
  /// **'Отмена'**
  String get ratingCancel;

  /// No description provided for @ratingSubmit.
  ///
  /// In ru, this message translates to:
  /// **'Отправить'**
  String get ratingSubmit;

  /// No description provided for @ratingSubmitted.
  ///
  /// In ru, this message translates to:
  /// **'Оценка отправлена.'**
  String get ratingSubmitted;

  /// No description provided for @ratingOptionsUnavailable.
  ///
  /// In ru, this message translates to:
  /// **'Сервер не вернул варианты оценки. Обновите заказ и повторите.'**
  String get ratingOptionsUnavailable;

  /// No description provided for @serverErrorStatus.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось загрузить данные: ошибка сервера {statusCode}.'**
  String serverErrorStatus(int statusCode);

  /// No description provided for @orderPaymentActionRequiredTitle.
  ///
  /// In ru, this message translates to:
  /// **'Требуется действие по оплате'**
  String get orderPaymentActionRequiredTitle;

  /// No description provided for @orderBindCardRequiredMessage.
  ///
  /// In ru, this message translates to:
  /// **'Для продолжения заказа привяжите банковскую карту. После успешной привязки заказ продолжится автоматически.'**
  String get orderBindCardRequiredMessage;

  /// No description provided for @orderBindCardButton.
  ///
  /// In ru, this message translates to:
  /// **'Привязать карту'**
  String get orderBindCardButton;

  /// No description provided for @orderWaitingClientActionMessage.
  ///
  /// In ru, this message translates to:
  /// **'Ожидается необходимое действие клиента для продолжения заказа.'**
  String get orderWaitingClientActionMessage;

  /// No description provided for @notificationsTitle.
  ///
  /// In ru, this message translates to:
  /// **'Уведомления'**
  String get notificationsTitle;

  /// No description provided for @notificationsReadAll.
  ///
  /// In ru, this message translates to:
  /// **'Прочитать все'**
  String get notificationsReadAll;

  /// No description provided for @notificationsUnreadCount.
  ///
  /// In ru, this message translates to:
  /// **'{count} непрочитанных'**
  String notificationsUnreadCount(int count);

  /// No description provided for @notificationsAll.
  ///
  /// In ru, this message translates to:
  /// **'Все'**
  String get notificationsAll;

  /// No description provided for @notificationsUnread.
  ///
  /// In ru, this message translates to:
  /// **'Непрочитанные'**
  String get notificationsUnread;

  /// No description provided for @notificationsNoneUnread.
  ///
  /// In ru, this message translates to:
  /// **'Непрочитанных уведомлений нет.'**
  String get notificationsNoneUnread;

  /// No description provided for @notificationsNone.
  ///
  /// In ru, this message translates to:
  /// **'Уведомлений пока нет.'**
  String get notificationsNone;

  /// No description provided for @notificationsXmppConnected.
  ///
  /// In ru, this message translates to:
  /// **'XMPP подключён'**
  String get notificationsXmppConnected;

  /// No description provided for @notificationsXmppConnecting.
  ///
  /// In ru, this message translates to:
  /// **'XMPP подключается'**
  String get notificationsXmppConnecting;

  /// No description provided for @notificationsXmppDisconnected.
  ///
  /// In ru, this message translates to:
  /// **'XMPP не подключён'**
  String get notificationsXmppDisconnected;

  /// No description provided for @appSettingsTitle.
  ///
  /// In ru, this message translates to:
  /// **'Настройки приложения'**
  String get appSettingsTitle;

  /// No description provided for @appSettingsNotificationsSubtitle.
  ///
  /// In ru, this message translates to:
  /// **'Тема, язык, звук и вибрация'**
  String get appSettingsNotificationsSubtitle;

  /// No description provided for @appSettingsAppearanceTitle.
  ///
  /// In ru, this message translates to:
  /// **'Оформление'**
  String get appSettingsAppearanceTitle;

  /// No description provided for @appSettingsAppearanceDescription.
  ///
  /// In ru, this message translates to:
  /// **'Светлая и тёмная темы используют цвета, присланные текущим сервисом.'**
  String get appSettingsAppearanceDescription;

  /// No description provided for @appSettingsLanguageTitle.
  ///
  /// In ru, this message translates to:
  /// **'Язык'**
  String get appSettingsLanguageTitle;

  /// No description provided for @appSettingsLanguageDescription.
  ///
  /// In ru, this message translates to:
  /// **'Можно использовать язык, заданный Сервисом, или выбрать язык приложения вручную.'**
  String get appSettingsLanguageDescription;

  /// No description provided for @languageServiceDefault.
  ///
  /// In ru, this message translates to:
  /// **'Язык Сервиса'**
  String get languageServiceDefault;

  /// No description provided for @languageRussian.
  ///
  /// In ru, this message translates to:
  /// **'Русский'**
  String get languageRussian;

  /// No description provided for @languageEnglish.
  ///
  /// In ru, this message translates to:
  /// **'English'**
  String get languageEnglish;

  /// No description provided for @themeSystem.
  ///
  /// In ru, this message translates to:
  /// **'Как в системе'**
  String get themeSystem;

  /// No description provided for @themeLight.
  ///
  /// In ru, this message translates to:
  /// **'Светлая'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In ru, this message translates to:
  /// **'Тёмная'**
  String get themeDark;

  /// No description provided for @appSettingsAttentionTitle.
  ///
  /// In ru, this message translates to:
  /// **'Сигналы действий по заказу'**
  String get appSettingsAttentionTitle;

  /// No description provided for @appSettingsAttentionDescription.
  ///
  /// In ru, this message translates to:
  /// **'Сигнал используется для действий по активному заказу. Предложение принять заказ получает более длительный повторяющийся сигнал, остальные напоминания — короткий.'**
  String get appSettingsAttentionDescription;

  /// No description provided for @attentionSound.
  ///
  /// In ru, this message translates to:
  /// **'Звук'**
  String get attentionSound;

  /// No description provided for @attentionVibration.
  ///
  /// In ru, this message translates to:
  /// **'Вибрация'**
  String get attentionVibration;

  /// No description provided for @attentionOff.
  ///
  /// In ru, this message translates to:
  /// **'Без сигнала'**
  String get attentionOff;

  /// No description provided for @editUserData.
  ///
  /// In ru, this message translates to:
  /// **'Изменить пользовательские данные'**
  String get editUserData;

  /// No description provided for @editUserDataSubtitle.
  ///
  /// In ru, this message translates to:
  /// **'Открыть личный кабинет сервиса'**
  String get editUserDataSubtitle;

  /// No description provided for @accountOpenFailed.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось открыть личный кабинет.'**
  String get accountOpenFailed;

  /// No description provided for @orderActionConfirmTitle.
  ///
  /// In ru, this message translates to:
  /// **'Подтвердите действие'**
  String get orderActionConfirmTitle;

  /// No description provided for @orderActionConfirmMessage.
  ///
  /// In ru, this message translates to:
  /// **'{action} для заказа №{orderId}? Отменить это действие после отправки может быть невозможно.'**
  String orderActionConfirmMessage(String action, int orderId);

  /// No description provided for @orderActionConfirmCancel.
  ///
  /// In ru, this message translates to:
  /// **'Не выполнять'**
  String get orderActionConfirmCancel;

  /// No description provided for @orderActionsTitle.
  ///
  /// In ru, this message translates to:
  /// **'Действия по заказу'**
  String get orderActionsTitle;

  /// No description provided for @notificationsRefresh.
  ///
  /// In ru, this message translates to:
  /// **'Обновить'**
  String get notificationsRefresh;

  /// No description provided for @notificationsLoadFailed.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось загрузить историю уведомлений. Проверьте подключение XMPP.'**
  String get notificationsLoadFailed;

  /// No description provided for @orderExecutionTitle.
  ///
  /// In ru, this message translates to:
  /// **'Ход исполнения'**
  String get orderExecutionTitle;

  /// No description provided for @orderExecutionOpen.
  ///
  /// In ru, this message translates to:
  /// **'Этапы исполнения'**
  String get orderExecutionOpen;

  /// No description provided for @orderExecutionModeFixed.
  ///
  /// In ru, this message translates to:
  /// **'Фиксированный план'**
  String get orderExecutionModeFixed;

  /// No description provided for @orderExecutionModeCatalog.
  ///
  /// In ru, this message translates to:
  /// **'Каталог этапов'**
  String get orderExecutionModeCatalog;

  /// No description provided for @orderExecutionModeDynamic.
  ///
  /// In ru, this message translates to:
  /// **'Динамический план'**
  String get orderExecutionModeDynamic;

  /// No description provided for @orderExecutionInitialTitle.
  ///
  /// In ru, this message translates to:
  /// **'Этапы исполнения'**
  String get orderExecutionInitialTitle;

  /// No description provided for @orderExecutionInitialConfigurableReorderHelp.
  ///
  /// In ru, this message translates to:
  /// **'Выберите начальные этапы и их порядок. Итоговый набор проверяет сервер.'**
  String get orderExecutionInitialConfigurableReorderHelp;

  /// No description provided for @orderExecutionInitialConfigurableHelp.
  ///
  /// In ru, this message translates to:
  /// **'Выберите начальные этапы из разрешённых сервером.'**
  String get orderExecutionInitialConfigurableHelp;

  /// No description provided for @orderExecutionInitialServerControlledHelp.
  ///
  /// In ru, this message translates to:
  /// **'Начальные этапы для этой услуги определяет сервер.'**
  String get orderExecutionInitialServerControlledHelp;

  /// No description provided for @orderExecutionUnavailable.
  ///
  /// In ru, this message translates to:
  /// **'Политика этапов настроена, но сейчас недоступна.'**
  String get orderExecutionUnavailable;

  /// No description provided for @orderExecutionInitialEmpty.
  ///
  /// In ru, this message translates to:
  /// **'Начальные этапы не выбраны.'**
  String get orderExecutionInitialEmpty;

  /// No description provided for @orderExecutionAddCustomStage.
  ///
  /// In ru, this message translates to:
  /// **'Свободный этап'**
  String get orderExecutionAddCustomStage;

  /// No description provided for @orderExecutionCustomDialogTitle.
  ///
  /// In ru, this message translates to:
  /// **'Добавить свободный этап'**
  String get orderExecutionCustomDialogTitle;

  /// No description provided for @orderExecutionCustomTitle.
  ///
  /// In ru, this message translates to:
  /// **'Название этапа'**
  String get orderExecutionCustomTitle;

  /// No description provided for @orderExecutionCustomDescription.
  ///
  /// In ru, this message translates to:
  /// **'Описание'**
  String get orderExecutionCustomDescription;

  /// No description provided for @orderExecutionBlocksCompletion.
  ///
  /// In ru, this message translates to:
  /// **'Блокирует завершение заказа'**
  String get orderExecutionBlocksCompletion;

  /// No description provided for @orderExecutionCancel.
  ///
  /// In ru, this message translates to:
  /// **'Отмена'**
  String get orderExecutionCancel;

  /// No description provided for @orderExecutionAdd.
  ///
  /// In ru, this message translates to:
  /// **'Добавить'**
  String get orderExecutionAdd;

  /// No description provided for @orderExecutionRequiredStage.
  ///
  /// In ru, this message translates to:
  /// **'Обязательный этап'**
  String get orderExecutionRequiredStage;

  /// No description provided for @orderExecutionMoveUp.
  ///
  /// In ru, this message translates to:
  /// **'Поднять выше'**
  String get orderExecutionMoveUp;

  /// No description provided for @orderExecutionMoveDown.
  ///
  /// In ru, this message translates to:
  /// **'Опустить ниже'**
  String get orderExecutionMoveDown;

  /// No description provided for @orderExecutionRemove.
  ///
  /// In ru, this message translates to:
  /// **'Удалить'**
  String get orderExecutionRemove;

  /// No description provided for @orderExecutionNotConfigured.
  ///
  /// In ru, this message translates to:
  /// **'Для этого заказа этапы исполнения не настроены.'**
  String get orderExecutionNotConfigured;

  /// No description provided for @orderExecutionNotInitialized.
  ///
  /// In ru, this message translates to:
  /// **'Пространство этапов ещё не инициализировано. Обновите экран после полного создания заказа.'**
  String get orderExecutionNotInitialized;

  /// No description provided for @orderExecutionNoStages.
  ///
  /// In ru, this message translates to:
  /// **'Доступных этапов исполнения пока нет.'**
  String get orderExecutionNoStages;

  /// No description provided for @orderExecutionRefresh.
  ///
  /// In ru, this message translates to:
  /// **'Обновить'**
  String get orderExecutionRefresh;

  /// No description provided for @orderExecutionCompletionAllowed.
  ///
  /// In ru, this message translates to:
  /// **'Заказ можно завершать, когда это разрешает его жизненный цикл.'**
  String get orderExecutionCompletionAllowed;

  /// No description provided for @orderExecutionCompletionBlocked.
  ///
  /// In ru, this message translates to:
  /// **'Завершение заказа блокируют невыполненные обязательные этапы.'**
  String get orderExecutionCompletionBlocked;

  /// No description provided for @orderExecutionStatusPending.
  ///
  /// In ru, this message translates to:
  /// **'В работе'**
  String get orderExecutionStatusPending;

  /// No description provided for @orderExecutionStatusCompleted.
  ///
  /// In ru, this message translates to:
  /// **'Выполнен'**
  String get orderExecutionStatusCompleted;

  /// No description provided for @orderExecutionChecklist.
  ///
  /// In ru, this message translates to:
  /// **'Чек-лист'**
  String get orderExecutionChecklist;

  /// No description provided for @orderExecutionComplete.
  ///
  /// In ru, this message translates to:
  /// **'Выполнить этап'**
  String get orderExecutionComplete;

  /// No description provided for @orderExecutionReopen.
  ///
  /// In ru, this message translates to:
  /// **'Вернуть этап'**
  String get orderExecutionReopen;

  /// No description provided for @orderExecutionSetBlocking.
  ///
  /// In ru, this message translates to:
  /// **'Изменить блокировку завершения'**
  String get orderExecutionSetBlocking;

  /// No description provided for @orderExecutionComment.
  ///
  /// In ru, this message translates to:
  /// **'Комментарий'**
  String get orderExecutionComment;

  /// No description provided for @orderExecutionCommentHint.
  ///
  /// In ru, this message translates to:
  /// **'Комментарий к этому этапу'**
  String get orderExecutionCommentHint;

  /// No description provided for @orderExecutionAddComment.
  ///
  /// In ru, this message translates to:
  /// **'Добавить комментарий'**
  String get orderExecutionAddComment;

  /// No description provided for @orderExecutionChecklistComplete.
  ///
  /// In ru, this message translates to:
  /// **'Выполнить'**
  String get orderExecutionChecklistComplete;

  /// No description provided for @orderExecutionChecklistReopen.
  ///
  /// In ru, this message translates to:
  /// **'Вернуть'**
  String get orderExecutionChecklistReopen;

  /// No description provided for @orderExecutionChecklistSkip.
  ///
  /// In ru, this message translates to:
  /// **'Пропустить'**
  String get orderExecutionChecklistSkip;

  /// No description provided for @orderExecutionTimeline.
  ///
  /// In ru, this message translates to:
  /// **'История исполнения'**
  String get orderExecutionTimeline;

  /// No description provided for @orderExecutionAddStage.
  ///
  /// In ru, this message translates to:
  /// **'Добавить этап'**
  String get orderExecutionAddStage;

  /// No description provided for @orderExecutionPlace.
  ///
  /// In ru, this message translates to:
  /// **'Место этапа'**
  String get orderExecutionPlace;

  /// No description provided for @orderExecutionArtifacts.
  ///
  /// In ru, this message translates to:
  /// **'Артефакты'**
  String get orderExecutionArtifacts;

  /// No description provided for @orderExecutionCorrespondence.
  ///
  /// In ru, this message translates to:
  /// **'Корреспонденция'**
  String get orderExecutionCorrespondence;

  /// No description provided for @orderExecutionAdditionalCosts.
  ///
  /// In ru, this message translates to:
  /// **'Дополнительные расходы'**
  String get orderExecutionAdditionalCosts;

  /// No description provided for @orderApproximateLocationTitle.
  ///
  /// In ru, this message translates to:
  /// **'Указать адрес приблизительно'**
  String get orderApproximateLocationTitle;

  /// No description provided for @orderApproximateLocationHelp.
  ///
  /// In ru, this message translates to:
  /// **'На сервер будет отправлено описание места без точных плановых координат.'**
  String get orderApproximateLocationHelp;

  /// No description provided for @additionalSpendingTitle.
  ///
  /// In ru, this message translates to:
  /// **'Дополнительные расходы'**
  String get additionalSpendingTitle;

  /// No description provided for @additionalSpendingPolicy.
  ///
  /// In ru, this message translates to:
  /// **'Разрешение на расходы'**
  String get additionalSpendingPolicy;

  /// No description provided for @additionalSpendingPurchasesAllowed.
  ///
  /// In ru, this message translates to:
  /// **'Разрешить исполнителю дополнительные покупки'**
  String get additionalSpendingPurchasesAllowed;

  /// No description provided for @additionalSpendingRelatedAllowed.
  ///
  /// In ru, this message translates to:
  /// **'Разрешить исполнителю заказывать связанные услуги'**
  String get additionalSpendingRelatedAllowed;

  /// No description provided for @additionalSpendingUnlimited.
  ///
  /// In ru, this message translates to:
  /// **'Без лимита'**
  String get additionalSpendingUnlimited;

  /// No description provided for @additionalSpendingLimit.
  ///
  /// In ru, this message translates to:
  /// **'Лимит'**
  String get additionalSpendingLimit;

  /// No description provided for @additionalSpendingImpactHelp.
  ///
  /// In ru, this message translates to:
  /// **'Подтверждённые дополнительные расходы увеличивают итоговую сумму заказа согласно серверным правилам оплаты.'**
  String get additionalSpendingImpactHelp;

  /// No description provided for @additionalSpendingSave.
  ///
  /// In ru, this message translates to:
  /// **'Сохранить'**
  String get additionalSpendingSave;

  /// No description provided for @additionalSpendingEditPolicy.
  ///
  /// In ru, this message translates to:
  /// **'Изменить разрешение'**
  String get additionalSpendingEditPolicy;

  /// No description provided for @additionalSpendingConfirmed.
  ///
  /// In ru, this message translates to:
  /// **'Подтверждено'**
  String get additionalSpendingConfirmed;

  /// No description provided for @additionalSpendingIncluded.
  ///
  /// In ru, this message translates to:
  /// **'Включено'**
  String get additionalSpendingIncluded;

  /// No description provided for @additionalSpendingRemaining.
  ///
  /// In ru, this message translates to:
  /// **'Осталось'**
  String get additionalSpendingRemaining;

  /// No description provided for @additionalSpendingNoLimit.
  ///
  /// In ru, this message translates to:
  /// **'Без лимита'**
  String get additionalSpendingNoLimit;

  /// No description provided for @additionalSpendingAddExpense.
  ///
  /// In ru, this message translates to:
  /// **'Добавить расход'**
  String get additionalSpendingAddExpense;

  /// No description provided for @additionalSpendingDraft.
  ///
  /// In ru, this message translates to:
  /// **'Черновик'**
  String get additionalSpendingDraft;

  /// No description provided for @additionalSpendingConfirmedState.
  ///
  /// In ru, this message translates to:
  /// **'Подтверждён'**
  String get additionalSpendingConfirmedState;

  /// No description provided for @additionalSpendingPurchaseTitle.
  ///
  /// In ru, this message translates to:
  /// **'Название'**
  String get additionalSpendingPurchaseTitle;

  /// No description provided for @additionalSpendingPurchaseDescription.
  ///
  /// In ru, this message translates to:
  /// **'Описание'**
  String get additionalSpendingPurchaseDescription;

  /// No description provided for @additionalSpendingPurchaseAmount.
  ///
  /// In ru, this message translates to:
  /// **'Сумма'**
  String get additionalSpendingPurchaseAmount;

  /// No description provided for @additionalSpendingCreateDraft.
  ///
  /// In ru, this message translates to:
  /// **'Сохранить черновик'**
  String get additionalSpendingCreateDraft;

  /// No description provided for @additionalSpendingProofs.
  ///
  /// In ru, this message translates to:
  /// **'Подтверждения'**
  String get additionalSpendingProofs;

  /// No description provided for @additionalSpendingAddProof.
  ///
  /// In ru, this message translates to:
  /// **'Добавить подтверждение'**
  String get additionalSpendingAddProof;

  /// No description provided for @additionalSpendingTakePhoto.
  ///
  /// In ru, this message translates to:
  /// **'Сфотографировать чек'**
  String get additionalSpendingTakePhoto;

  /// No description provided for @additionalSpendingPickImage.
  ///
  /// In ru, this message translates to:
  /// **'Выбрать изображение'**
  String get additionalSpendingPickImage;

  /// No description provided for @additionalSpendingPickFile.
  ///
  /// In ru, this message translates to:
  /// **'Выбрать файл'**
  String get additionalSpendingPickFile;

  /// No description provided for @additionalSpendingConfirm.
  ///
  /// In ru, this message translates to:
  /// **'Подтвердить расход'**
  String get additionalSpendingConfirm;

  /// No description provided for @additionalSpendingCancelDraft.
  ///
  /// In ru, this message translates to:
  /// **'Отменить черновик'**
  String get additionalSpendingCancelDraft;

  /// No description provided for @additionalSpendingNoPurchases.
  ///
  /// In ru, this message translates to:
  /// **'Расходов пока нет.'**
  String get additionalSpendingNoPurchases;

  /// No description provided for @additionalSpendingProofRequired.
  ///
  /// In ru, this message translates to:
  /// **'Для подтверждения расхода сначала загрузите чек или другой документ.'**
  String get additionalSpendingProofRequired;

  /// No description provided for @additionalSpendingPolicyUpdateFailed.
  ///
  /// In ru, this message translates to:
  /// **'Заказ создан, но разрешение на дополнительные расходы сохранить не удалось. Его можно настроить в карточке заказа.'**
  String get additionalSpendingPolicyUpdateFailed;

  /// No description provided for @additionalSpendingMainService.
  ///
  /// In ru, this message translates to:
  /// **'Основная услуга'**
  String get additionalSpendingMainService;

  /// No description provided for @additionalSpendingExpenses.
  ///
  /// In ru, this message translates to:
  /// **'Дополнительные расходы'**
  String get additionalSpendingExpenses;

  /// No description provided for @additionalSpendingProcessingFee.
  ///
  /// In ru, this message translates to:
  /// **'Комиссия за обработку дополнительных расходов'**
  String get additionalSpendingProcessingFee;

  /// No description provided for @additionalSpendingTotalPayable.
  ///
  /// In ru, this message translates to:
  /// **'Итого к оплате'**
  String get additionalSpendingTotalPayable;

  /// No description provided for @additionalSpendingProviderReward.
  ///
  /// In ru, this message translates to:
  /// **'Вознаграждение за основную услугу'**
  String get additionalSpendingProviderReward;

  /// No description provided for @additionalSpendingProviderReimbursement.
  ///
  /// In ru, this message translates to:
  /// **'Возмещение подтверждённых расходов'**
  String get additionalSpendingProviderReimbursement;

  /// No description provided for @additionalSpendingPaymentBreakdown.
  ///
  /// In ru, this message translates to:
  /// **'Расчёт оплаты'**
  String get additionalSpendingPaymentBreakdown;

  /// No description provided for @additionalSpendingStageExpense.
  ///
  /// In ru, this message translates to:
  /// **'Добавить расход к этапу'**
  String get additionalSpendingStageExpense;

  /// No description provided for @additionalSpendingRefresh.
  ///
  /// In ru, this message translates to:
  /// **'Обновить'**
  String get additionalSpendingRefresh;

  /// No description provided for @additionalSpendingAllowed.
  ///
  /// In ru, this message translates to:
  /// **'разрешены'**
  String get additionalSpendingAllowed;

  /// No description provided for @additionalSpendingForbidden.
  ///
  /// In ru, this message translates to:
  /// **'запрещены'**
  String get additionalSpendingForbidden;

  /// No description provided for @additionalSpendingPolicyDisabled.
  ///
  /// In ru, this message translates to:
  /// **'Дополнительные расходы не разрешены.'**
  String get additionalSpendingPolicyDisabled;

  /// No description provided for @termServiceCategorySingular.
  ///
  /// In ru, this message translates to:
  /// **'Категория услуги'**
  String get termServiceCategorySingular;

  /// No description provided for @termServiceCategoryPlural.
  ///
  /// In ru, this message translates to:
  /// **'Категории услуг'**
  String get termServiceCategoryPlural;

  /// No description provided for @termServiceCategoryGenitiveSingular.
  ///
  /// In ru, this message translates to:
  /// **'Категории услуги'**
  String get termServiceCategoryGenitiveSingular;

  /// No description provided for @termServiceCategoryGenitivePlural.
  ///
  /// In ru, this message translates to:
  /// **'Категорий услуг'**
  String get termServiceCategoryGenitivePlural;

  /// No description provided for @termTariffSingular.
  ///
  /// In ru, this message translates to:
  /// **'Тариф'**
  String get termTariffSingular;

  /// No description provided for @termTariffPlural.
  ///
  /// In ru, this message translates to:
  /// **'Тарифы'**
  String get termTariffPlural;

  /// No description provided for @termTariffGenitiveSingular.
  ///
  /// In ru, this message translates to:
  /// **'Тарифа'**
  String get termTariffGenitiveSingular;

  /// No description provided for @termTariffGenitivePlural.
  ///
  /// In ru, this message translates to:
  /// **'Тарифов'**
  String get termTariffGenitivePlural;

  /// No description provided for @termExecutorSingular.
  ///
  /// In ru, this message translates to:
  /// **'Исполнитель'**
  String get termExecutorSingular;

  /// No description provided for @termExecutorPlural.
  ///
  /// In ru, this message translates to:
  /// **'Исполнители'**
  String get termExecutorPlural;

  /// No description provided for @termExecutorGenitiveSingular.
  ///
  /// In ru, this message translates to:
  /// **'Исполнителя'**
  String get termExecutorGenitiveSingular;

  /// No description provided for @termExecutorGenitivePlural.
  ///
  /// In ru, this message translates to:
  /// **'Исполнителей'**
  String get termExecutorGenitivePlural;

  /// No description provided for @termClientSingular.
  ///
  /// In ru, this message translates to:
  /// **'Клиент'**
  String get termClientSingular;

  /// No description provided for @termClientPlural.
  ///
  /// In ru, this message translates to:
  /// **'Клиенты'**
  String get termClientPlural;

  /// No description provided for @termClientGenitiveSingular.
  ///
  /// In ru, this message translates to:
  /// **'Клиента'**
  String get termClientGenitiveSingular;

  /// No description provided for @termClientGenitivePlural.
  ///
  /// In ru, this message translates to:
  /// **'Клиентов'**
  String get termClientGenitivePlural;

  /// No description provided for @termPartnerSingular.
  ///
  /// In ru, this message translates to:
  /// **'Партнёр'**
  String get termPartnerSingular;

  /// No description provided for @termPartnerPlural.
  ///
  /// In ru, this message translates to:
  /// **'Партнёры'**
  String get termPartnerPlural;

  /// No description provided for @termPartnerGenitiveSingular.
  ///
  /// In ru, this message translates to:
  /// **'Партнёра'**
  String get termPartnerGenitiveSingular;

  /// No description provided for @termPartnerGenitivePlural.
  ///
  /// In ru, this message translates to:
  /// **'Партнёров'**
  String get termPartnerGenitivePlural;

  /// No description provided for @termCompanySingular.
  ///
  /// In ru, this message translates to:
  /// **'Компания'**
  String get termCompanySingular;

  /// No description provided for @termCompanyPlural.
  ///
  /// In ru, this message translates to:
  /// **'Компании'**
  String get termCompanyPlural;

  /// No description provided for @termCompanyGenitiveSingular.
  ///
  /// In ru, this message translates to:
  /// **'Компании'**
  String get termCompanyGenitiveSingular;

  /// No description provided for @termCompanyGenitivePlural.
  ///
  /// In ru, this message translates to:
  /// **'Компаний'**
  String get termCompanyGenitivePlural;

  /// No description provided for @termCorporateClientSingular.
  ///
  /// In ru, this message translates to:
  /// **'Корпоративный клиент'**
  String get termCorporateClientSingular;

  /// No description provided for @termCorporateClientPlural.
  ///
  /// In ru, this message translates to:
  /// **'Корпоративные клиенты'**
  String get termCorporateClientPlural;

  /// No description provided for @termCorporateClientGenitiveSingular.
  ///
  /// In ru, this message translates to:
  /// **'Корпоративного клиента'**
  String get termCorporateClientGenitiveSingular;

  /// No description provided for @termCorporateClientGenitivePlural.
  ///
  /// In ru, this message translates to:
  /// **'Корпоративных клиентов'**
  String get termCorporateClientGenitivePlural;

  /// No description provided for @termServiceOfferSingular.
  ///
  /// In ru, this message translates to:
  /// **'Предложение услуги'**
  String get termServiceOfferSingular;

  /// No description provided for @termServiceOfferPlural.
  ///
  /// In ru, this message translates to:
  /// **'Предложения услуг'**
  String get termServiceOfferPlural;

  /// No description provided for @termServiceOfferGenitiveSingular.
  ///
  /// In ru, this message translates to:
  /// **'Предложения услуги'**
  String get termServiceOfferGenitiveSingular;

  /// No description provided for @termServiceOfferGenitivePlural.
  ///
  /// In ru, this message translates to:
  /// **'Предложений услуг'**
  String get termServiceOfferGenitivePlural;

  /// No description provided for @termRecipientSingular.
  ///
  /// In ru, this message translates to:
  /// **'Получатель'**
  String get termRecipientSingular;

  /// No description provided for @termRecipientPlural.
  ///
  /// In ru, this message translates to:
  /// **'Получатели'**
  String get termRecipientPlural;

  /// No description provided for @termRecipientGenitiveSingular.
  ///
  /// In ru, this message translates to:
  /// **'Получателя'**
  String get termRecipientGenitiveSingular;

  /// No description provided for @termRecipientGenitivePlural.
  ///
  /// In ru, this message translates to:
  /// **'Получателей'**
  String get termRecipientGenitivePlural;

  /// No description provided for @termServiceSingular.
  ///
  /// In ru, this message translates to:
  /// **'Сервис'**
  String get termServiceSingular;

  /// No description provided for @termServicePlural.
  ///
  /// In ru, this message translates to:
  /// **'Сервисы'**
  String get termServicePlural;

  /// No description provided for @termServiceGenitiveSingular.
  ///
  /// In ru, this message translates to:
  /// **'Сервиса'**
  String get termServiceGenitiveSingular;

  /// No description provided for @termServiceGenitivePlural.
  ///
  /// In ru, this message translates to:
  /// **'Сервисов'**
  String get termServiceGenitivePlural;

  /// No description provided for @termMetaserviceSingular.
  ///
  /// In ru, this message translates to:
  /// **'Метасервис'**
  String get termMetaserviceSingular;

  /// No description provided for @termMetaservicePlural.
  ///
  /// In ru, this message translates to:
  /// **'Метасервисы'**
  String get termMetaservicePlural;

  /// No description provided for @termMetaserviceGenitiveSingular.
  ///
  /// In ru, this message translates to:
  /// **'Метасервиса'**
  String get termMetaserviceGenitiveSingular;

  /// No description provided for @termMetaserviceGenitivePlural.
  ///
  /// In ru, this message translates to:
  /// **'Метасервисов'**
  String get termMetaserviceGenitivePlural;

  /// No description provided for @termResourceSingular.
  ///
  /// In ru, this message translates to:
  /// **'Ресурс'**
  String get termResourceSingular;

  /// No description provided for @termResourcePlural.
  ///
  /// In ru, this message translates to:
  /// **'Ресурсы'**
  String get termResourcePlural;

  /// No description provided for @termResourceGenitiveSingular.
  ///
  /// In ru, this message translates to:
  /// **'Ресурса'**
  String get termResourceGenitiveSingular;

  /// No description provided for @termResourceGenitivePlural.
  ///
  /// In ru, this message translates to:
  /// **'Ресурсов'**
  String get termResourceGenitivePlural;

  /// No description provided for @termTariffTypeSingular.
  ///
  /// In ru, this message translates to:
  /// **'Тип тарификации'**
  String get termTariffTypeSingular;

  /// No description provided for @termTariffTypePlural.
  ///
  /// In ru, this message translates to:
  /// **'Типы тарификации'**
  String get termTariffTypePlural;

  /// No description provided for @termTariffTypeGenitiveSingular.
  ///
  /// In ru, this message translates to:
  /// **'Типа тарификации'**
  String get termTariffTypeGenitiveSingular;

  /// No description provided for @termTariffTypeGenitivePlural.
  ///
  /// In ru, this message translates to:
  /// **'Типов тарификации'**
  String get termTariffTypeGenitivePlural;

  /// No description provided for @termServiceItemSingular.
  ///
  /// In ru, this message translates to:
  /// **'Услуга'**
  String get termServiceItemSingular;

  /// No description provided for @termServiceItemPlural.
  ///
  /// In ru, this message translates to:
  /// **'Услуги'**
  String get termServiceItemPlural;

  /// No description provided for @termServiceItemGenitiveSingular.
  ///
  /// In ru, this message translates to:
  /// **'Услуги'**
  String get termServiceItemGenitiveSingular;

  /// No description provided for @termServiceItemGenitivePlural.
  ///
  /// In ru, this message translates to:
  /// **'Услуг'**
  String get termServiceItemGenitivePlural;

  /// No description provided for @orderCreatePrefillCategoryMissing.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось определить заданную категорию услуги.'**
  String get orderCreatePrefillCategoryMissing;

  /// No description provided for @orderCreatePrefillCategoryUnavailable.
  ///
  /// In ru, this message translates to:
  /// **'Заданная категория недоступна в текущем контексте заказа.'**
  String get orderCreatePrefillCategoryUnavailable;

  /// No description provided for @orderCreatePrefillTariffMissing.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось определить заданный тариф.'**
  String get orderCreatePrefillTariffMissing;

  /// No description provided for @orderCreatePrefillTariffUnavailable.
  ///
  /// In ru, this message translates to:
  /// **'Заданный тариф недоступен в текущем контексте заказа.'**
  String get orderCreatePrefillTariffUnavailable;

  /// No description provided for @orderCreatePrefillProviderUnavailable.
  ///
  /// In ru, this message translates to:
  /// **'Заданный исполнитель недоступен для выбранного тарифа.'**
  String get orderCreatePrefillProviderUnavailable;

  /// No description provided for @orderCreatePrefillProviderResourceMismatch.
  ///
  /// In ru, this message translates to:
  /// **'Заданный исполнитель не относится к ресурсу предложения.'**
  String get orderCreatePrefillProviderResourceMismatch;

  /// No description provided for @orderCreatePrefillProviderRequiredForResource.
  ///
  /// In ru, this message translates to:
  /// **'Для ресурса предложения необходимо выбрать исполнителя.'**
  String get orderCreatePrefillProviderRequiredForResource;

  /// No description provided for @orderSavedAddressMissingCoordinates.
  ///
  /// In ru, this message translates to:
  /// **'У сохранённого адреса отсутствуют координаты.'**
  String get orderSavedAddressMissingCoordinates;

  /// No description provided for @orderLocationAutoFailed.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось определить геопозицию. Выберите адрес вручную.'**
  String get orderLocationAutoFailed;

  /// No description provided for @orderLocationFailed.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось получить геопозицию. Проверьте разрешение и выберите адрес вручную.'**
  String get orderLocationFailed;

  /// No description provided for @orderScheduleStartRequired.
  ///
  /// In ru, this message translates to:
  /// **'Укажите дату и время начала заказа.'**
  String get orderScheduleStartRequired;

  /// No description provided for @orderScheduleStartPast.
  ///
  /// In ru, this message translates to:
  /// **'Время начала не может быть в прошлом.'**
  String get orderScheduleStartPast;

  /// No description provided for @orderScheduleFinishRequired.
  ///
  /// In ru, this message translates to:
  /// **'Укажите желаемое время завершения.'**
  String get orderScheduleFinishRequired;

  /// No description provided for @orderScheduleFinishAfterStart.
  ///
  /// In ru, this message translates to:
  /// **'Желаемое завершение должно быть позже начала.'**
  String get orderScheduleFinishAfterStart;

  /// No description provided for @orderPersonalClientProfileCreated.
  ///
  /// In ru, this message translates to:
  /// **'Личный профиль клиента создан.'**
  String get orderPersonalClientProfileCreated;

  /// No description provided for @orderPersonalClientCabinetOpenFailed.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось открыть кабинет клиента.'**
  String get orderPersonalClientCabinetOpenFailed;

  /// No description provided for @orderPrefillFixMismatch.
  ///
  /// In ru, this message translates to:
  /// **'Исправьте несовместимость предзаполненных параметров.'**
  String get orderPrefillFixMismatch;

  /// No description provided for @orderRequestedDurationLabel.
  ///
  /// In ru, this message translates to:
  /// **'Длительность заказа'**
  String get orderRequestedDurationLabel;

  /// No description provided for @orderRequestedDurationHelp.
  ///
  /// In ru, this message translates to:
  /// **'Укажите длительность конкретного заказа в единице, заданной тарифом. Она не является количеством, ценой или договорным сроком.'**
  String get orderRequestedDurationHelp;

  /// No description provided for @orderRequestedDurationRequired.
  ///
  /// In ru, this message translates to:
  /// **'Укажите длительность заказа.'**
  String get orderRequestedDurationRequired;

  /// No description provided for @orderRequestedDurationInvalid.
  ///
  /// In ru, this message translates to:
  /// **'Укажите положительное число: до 7 цифр до точки и до 2 после неё.'**
  String get orderRequestedDurationInvalid;

  /// No description provided for @orderRequestedDurationCalendarInteger.
  ///
  /// In ru, this message translates to:
  /// **'Месяцы и годы задаются целым числом.'**
  String get orderRequestedDurationCalendarInteger;

  /// No description provided for @orderRequestedDurationDetail.
  ///
  /// In ru, this message translates to:
  /// **'Запрошенная длительность'**
  String get orderRequestedDurationDetail;

  /// No description provided for @orderQuantityRequired.
  ///
  /// In ru, this message translates to:
  /// **'Укажите количество.'**
  String get orderQuantityRequired;

  /// No description provided for @orderQuantityPrecision.
  ///
  /// In ru, this message translates to:
  /// **'До 9 цифр до точки и до 3 после неё.'**
  String get orderQuantityPrecision;

  /// No description provided for @orderQuantityPositive.
  ///
  /// In ru, this message translates to:
  /// **'Количество должно быть больше нуля.'**
  String get orderQuantityPositive;

  /// No description provided for @orderNotDetermined.
  ///
  /// In ru, this message translates to:
  /// **'Не определено'**
  String get orderNotDetermined;

  /// No description provided for @orderCreateTitle.
  ///
  /// In ru, this message translates to:
  /// **'Новый заказ'**
  String get orderCreateTitle;

  /// No description provided for @orderPrefillLockedTitle.
  ///
  /// In ru, this message translates to:
  /// **'Часть данных уже задана'**
  String get orderPrefillLockedTitle;

  /// No description provided for @orderPrefillLockedHelp.
  ///
  /// In ru, this message translates to:
  /// **'Поля с замком получены из выбранного предложения или предыдущего экрана и не редактируются.'**
  String get orderPrefillLockedHelp;

  /// No description provided for @commonRetry.
  ///
  /// In ru, this message translates to:
  /// **'Повторить'**
  String get commonRetry;

  /// No description provided for @orderTypeLabel.
  ///
  /// In ru, this message translates to:
  /// **'Тип заказа'**
  String get orderTypeLabel;

  /// No description provided for @orderPersonalType.
  ///
  /// In ru, this message translates to:
  /// **'Личный заказ'**
  String get orderPersonalType;

  /// No description provided for @orderCorporateType.
  ///
  /// In ru, this message translates to:
  /// **'Корпоративный заказ'**
  String get orderCorporateType;

  /// No description provided for @orderChooseOrganization.
  ///
  /// In ru, this message translates to:
  /// **'Выберите организацию'**
  String get orderChooseOrganization;

  /// No description provided for @orderChooseValue.
  ///
  /// In ru, this message translates to:
  /// **'Выберите {value}'**
  String orderChooseValue(String value);

  /// No description provided for @orderQuantityLabel.
  ///
  /// In ru, this message translates to:
  /// **'Количество'**
  String get orderQuantityLabel;

  /// No description provided for @orderQuantityHelp.
  ///
  /// In ru, this message translates to:
  /// **'Количество единиц услуги'**
  String get orderQuantityHelp;

  /// No description provided for @orderLockedPrefillDefault.
  ///
  /// In ru, this message translates to:
  /// **'Задано предыдущим экраном или предложением.'**
  String get orderLockedPrefillDefault;

  /// No description provided for @orderLockedPrefillResource.
  ///
  /// In ru, this message translates to:
  /// **'Задано предложением · ресурс #{resourceId}.'**
  String orderLockedPrefillResource(int resourceId);

  /// No description provided for @orderPrefillInvalidTitle.
  ///
  /// In ru, this message translates to:
  /// **'Невозможно использовать переданные параметры'**
  String get orderPrefillInvalidTitle;

  /// No description provided for @orderCheckParametersTitle.
  ///
  /// In ru, this message translates to:
  /// **'Проверьте параметры заказа'**
  String get orderCheckParametersTitle;

  /// No description provided for @orderTitleLabel.
  ///
  /// In ru, this message translates to:
  /// **'Название заказа'**
  String get orderTitleLabel;

  /// No description provided for @orderTitleRequired.
  ///
  /// In ru, this message translates to:
  /// **'Укажите название'**
  String get orderTitleRequired;

  /// No description provided for @orderStartPlace.
  ///
  /// In ru, this message translates to:
  /// **'Место начала'**
  String get orderStartPlace;

  /// No description provided for @orderFinishSamePlaceTitle.
  ///
  /// In ru, this message translates to:
  /// **'Завершение там же'**
  String get orderFinishSamePlaceTitle;

  /// No description provided for @orderFinishSamePlaceYes.
  ///
  /// In ru, this message translates to:
  /// **'Место завершения совпадает с местом начала.'**
  String get orderFinishSamePlaceYes;

  /// No description provided for @orderFinishSamePlaceNo.
  ///
  /// In ru, this message translates to:
  /// **'Укажите отдельное место завершения.'**
  String get orderFinishSamePlaceNo;

  /// No description provided for @orderFinishPlace.
  ///
  /// In ru, this message translates to:
  /// **'Место завершения'**
  String get orderFinishPlace;

  /// No description provided for @commonComment.
  ///
  /// In ru, this message translates to:
  /// **'Комментарий'**
  String get commonComment;

  /// No description provided for @orderPlaceAction.
  ///
  /// In ru, this message translates to:
  /// **'Разместить заказ'**
  String get orderPlaceAction;

  /// No description provided for @orderSaveDraftAction.
  ///
  /// In ru, this message translates to:
  /// **'Сохранить черновик'**
  String get orderSaveDraftAction;

  /// No description provided for @orderScheduleTitle.
  ///
  /// In ru, this message translates to:
  /// **'Время выполнения'**
  String get orderScheduleTitle;

  /// No description provided for @orderScheduleNow.
  ///
  /// In ru, this message translates to:
  /// **'Сейчас'**
  String get orderScheduleNow;

  /// No description provided for @orderScheduleScheduled.
  ///
  /// In ru, this message translates to:
  /// **'На время'**
  String get orderScheduleScheduled;

  /// No description provided for @orderScheduleStart.
  ///
  /// In ru, this message translates to:
  /// **'Начало заказа'**
  String get orderScheduleStart;

  /// No description provided for @orderScheduleIncludeFinish.
  ///
  /// In ru, this message translates to:
  /// **'Указать желаемое завершение'**
  String get orderScheduleIncludeFinish;

  /// No description provided for @orderScheduleFinishHelp.
  ///
  /// In ru, this message translates to:
  /// **'Исполнитель увидит желаемое время окончания заказа.'**
  String get orderScheduleFinishHelp;

  /// No description provided for @orderScheduleFinish.
  ///
  /// In ru, this message translates to:
  /// **'Желаемое завершение'**
  String get orderScheduleFinish;

  /// No description provided for @orderScheduleLocked.
  ///
  /// In ru, this message translates to:
  /// **'Поля времени с замком нельзя изменить.'**
  String get orderScheduleLocked;

  /// No description provided for @orderSchedulePickDateTime.
  ///
  /// In ru, this message translates to:
  /// **'Выберите дату и время'**
  String get orderSchedulePickDateTime;

  /// No description provided for @orderDetailOrderService.
  ///
  /// In ru, this message translates to:
  /// **'Заказ №{orderId} • {serviceName}'**
  String orderDetailOrderService(int orderId, String serviceName);

  /// No description provided for @orderDetailStartLocation.
  ///
  /// In ru, this message translates to:
  /// **'Начало'**
  String get orderDetailStartLocation;

  /// No description provided for @orderDetailFinishLocation.
  ///
  /// In ru, this message translates to:
  /// **'Завершение'**
  String get orderDetailFinishLocation;

  /// No description provided for @orderDetailNotSpecified.
  ///
  /// In ru, this message translates to:
  /// **'Не указано'**
  String get orderDetailNotSpecified;

  /// No description provided for @orderDetailTimeStart.
  ///
  /// In ru, this message translates to:
  /// **'Начало по времени'**
  String get orderDetailTimeStart;

  /// No description provided for @orderDetailRequestedFinish.
  ///
  /// In ru, this message translates to:
  /// **'Желаемое завершение'**
  String get orderDetailRequestedFinish;

  /// No description provided for @orderDetailPredictedFinish.
  ///
  /// In ru, this message translates to:
  /// **'Расчётное завершение'**
  String get orderDetailPredictedFinish;

  /// No description provided for @orderDetailOrganization.
  ///
  /// In ru, this message translates to:
  /// **'Организация'**
  String get orderDetailOrganization;

  /// No description provided for @orderDetailPrice.
  ///
  /// In ru, this message translates to:
  /// **'Стоимость'**
  String get orderDetailPrice;

  /// No description provided for @orderDetailPriceValue.
  ///
  /// In ru, this message translates to:
  /// **'{price} ₽'**
  String orderDetailPriceValue(String price);

  /// No description provided for @orderDetailMap.
  ///
  /// In ru, this message translates to:
  /// **'Карта'**
  String get orderDetailMap;

  /// No description provided for @orderDetailChats.
  ///
  /// In ru, this message translates to:
  /// **'Чаты'**
  String get orderDetailChats;

  /// No description provided for @orderDetailPay.
  ///
  /// In ru, this message translates to:
  /// **'Оплатить'**
  String get orderDetailPay;

  /// No description provided for @orderDetailRate.
  ///
  /// In ru, this message translates to:
  /// **'Оценить'**
  String get orderDetailRate;

  /// No description provided for @orderDetailProgress.
  ///
  /// In ru, this message translates to:
  /// **'Ход заказа'**
  String get orderDetailProgress;

  /// No description provided for @orderDetailTerms.
  ///
  /// In ru, this message translates to:
  /// **'Условия заказа'**
  String get orderDetailTerms;

  /// No description provided for @orderDetailActionRequired.
  ///
  /// In ru, this message translates to:
  /// **'Требуется действие'**
  String get orderDetailActionRequired;

  /// No description provided for @orderPaymentUrlMissing.
  ///
  /// In ru, this message translates to:
  /// **'Сервер не вернул ссылку для оплаты'**
  String get orderPaymentUrlMissing;

  /// No description provided for @orderLocationUnavailable.
  ///
  /// In ru, this message translates to:
  /// **'Геопозиция недоступна'**
  String get orderLocationUnavailable;

  /// No description provided for @durationUnitMinutes.
  ///
  /// In ru, this message translates to:
  /// **'минуты'**
  String get durationUnitMinutes;

  /// No description provided for @durationUnitHours.
  ///
  /// In ru, this message translates to:
  /// **'часы'**
  String get durationUnitHours;

  /// No description provided for @durationUnitDays.
  ///
  /// In ru, this message translates to:
  /// **'дни'**
  String get durationUnitDays;

  /// No description provided for @durationUnitWeeks.
  ///
  /// In ru, this message translates to:
  /// **'недели'**
  String get durationUnitWeeks;

  /// No description provided for @durationUnitMonths.
  ///
  /// In ru, this message translates to:
  /// **'месяцы'**
  String get durationUnitMonths;

  /// No description provided for @durationUnitYears.
  ///
  /// In ru, this message translates to:
  /// **'годы'**
  String get durationUnitYears;

  /// No description provided for @orderProviderRequirementsTitle.
  ///
  /// In ru, this message translates to:
  /// **'Дополнительные требования к Исполнителю'**
  String get orderProviderRequirementsTitle;

  /// No description provided for @orderProviderRequirementsHelp.
  ///
  /// In ru, this message translates to:
  /// **'Можно добавить только заранее настроенные необязательные требования к Исполнителю. Выбранные пункты становятся обязательными для этого Заказа.'**
  String get orderProviderRequirementsHelp;

  /// No description provided for @orderProviderRequirementsEffectiveHelp.
  ///
  /// In ru, this message translates to:
  /// **'Итоговые требования к Исполнителю для этого Заказа: унаследованные правила и дополнения Заказа.'**
  String get orderProviderRequirementsEffectiveHelp;

  /// No description provided for @orderProviderRequirementOrderDelta.
  ///
  /// In ru, this message translates to:
  /// **'Добавлено для этого Заказа'**
  String get orderProviderRequirementOrderDelta;

  /// No description provided for @orderProviderRequirementSatisfied.
  ///
  /// In ru, this message translates to:
  /// **'Выполнено'**
  String get orderProviderRequirementSatisfied;

  /// No description provided for @orderProviderRequirementRequired.
  ///
  /// In ru, this message translates to:
  /// **'Требуется'**
  String get orderProviderRequirementRequired;

  /// No description provided for @orderProviderRequirementsInherited.
  ///
  /// In ru, this message translates to:
  /// **'Унаследовано'**
  String get orderProviderRequirementsInherited;

  /// No description provided for @orderProviderRequirementsDelta.
  ///
  /// In ru, this message translates to:
  /// **'Добавлено в этом Заказе'**
  String get orderProviderRequirementsDelta;

  /// No description provided for @orderProviderRequirementsEffective.
  ///
  /// In ru, this message translates to:
  /// **'Итоговые требования'**
  String get orderProviderRequirementsEffective;

  /// No description provided for @orderProviderRequirementNotEvaluated.
  ///
  /// In ru, this message translates to:
  /// **'Не проверено'**
  String get orderProviderRequirementNotEvaluated;

  /// No description provided for @activeOrderCompletedOffersHint.
  ///
  /// In ru, this message translates to:
  /// **'Активный заказ завершён. Проверьте доступность предложений.'**
  String get activeOrderCompletedOffersHint;

  /// No description provided for @supportTitle.
  ///
  /// In ru, this message translates to:
  /// **'Поддержка'**
  String get supportTitle;

  /// No description provided for @supportTickets.
  ///
  /// In ru, this message translates to:
  /// **'Заявки'**
  String get supportTickets;

  /// No description provided for @supportRefresh.
  ///
  /// In ru, this message translates to:
  /// **'Обновить'**
  String get supportRefresh;

  /// No description provided for @supportRooms.
  ///
  /// In ru, this message translates to:
  /// **'Комнаты'**
  String get supportRooms;

  /// No description provided for @supportRoomsEmpty.
  ///
  /// In ru, this message translates to:
  /// **'Доступных комнат пока нет.'**
  String get supportRoomsEmpty;

  /// No description provided for @supportConversations.
  ///
  /// In ru, this message translates to:
  /// **'Активные беседы'**
  String get supportConversations;

  /// No description provided for @supportConversationsEmpty.
  ///
  /// In ru, this message translates to:
  /// **'Личных бесед пока нет.'**
  String get supportConversationsEmpty;

  /// No description provided for @supportDiagnostics.
  ///
  /// In ru, this message translates to:
  /// **'Диагностика'**
  String get supportDiagnostics;

  /// No description provided for @supportDiagnosticsEmpty.
  ///
  /// In ru, this message translates to:
  /// **'События от обработчиков пока не поступали.'**
  String get supportDiagnosticsEmpty;

  /// No description provided for @supportChatUnavailable.
  ///
  /// In ru, this message translates to:
  /// **'Поддержка через XMPP недоступна.'**
  String get supportChatUnavailable;

  /// No description provided for @supportChatConnected.
  ///
  /// In ru, this message translates to:
  /// **'XMPP подключён'**
  String get supportChatConnected;

  /// No description provided for @supportChatError.
  ///
  /// In ru, this message translates to:
  /// **'Ошибка подключения XMPP'**
  String get supportChatError;

  /// No description provided for @supportChatConnecting.
  ///
  /// In ru, this message translates to:
  /// **'Подключение к XMPP…'**
  String get supportChatConnecting;

  /// No description provided for @supportYourMessage.
  ///
  /// In ru, this message translates to:
  /// **'Вы: {message}'**
  String supportYourMessage(String message);

  /// No description provided for @ticketMine.
  ///
  /// In ru, this message translates to:
  /// **'Мои'**
  String get ticketMine;

  /// No description provided for @ticketCreatedByMe.
  ///
  /// In ru, this message translates to:
  /// **'Созданные мной'**
  String get ticketCreatedByMe;

  /// No description provided for @ticketAccessible.
  ///
  /// In ru, this message translates to:
  /// **'Все доступные'**
  String get ticketAccessible;

  /// No description provided for @ticketEmpty.
  ///
  /// In ru, this message translates to:
  /// **'В этом разделе пока нет заявок.'**
  String get ticketEmpty;

  /// No description provided for @ticketSectionEmpty.
  ///
  /// In ru, this message translates to:
  /// **'Пока ничего нет.'**
  String get ticketSectionEmpty;

  /// No description provided for @ticketNumber.
  ///
  /// In ru, this message translates to:
  /// **'Заявка №{id}'**
  String ticketNumber(int id);

  /// No description provided for @ticketDue.
  ///
  /// In ru, this message translates to:
  /// **'Срок до {date}'**
  String ticketDue(String date);

  /// No description provided for @ticketLoadMore.
  ///
  /// In ru, this message translates to:
  /// **'Загрузить ещё'**
  String get ticketLoadMore;

  /// No description provided for @ticketAttach.
  ///
  /// In ru, this message translates to:
  /// **'Добавить файл'**
  String get ticketAttach;

  /// No description provided for @ticketAttachments.
  ///
  /// In ru, this message translates to:
  /// **'Вложения'**
  String get ticketAttachments;

  /// No description provided for @ticketFileTooLarge.
  ///
  /// In ru, this message translates to:
  /// **'Размер файла должен быть не больше 5 МБ.'**
  String get ticketFileTooLarge;

  /// No description provided for @ticketFileOpenFailed.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось открыть файл.'**
  String get ticketFileOpenFailed;

  /// No description provided for @ticketOpenFile.
  ///
  /// In ru, this message translates to:
  /// **'Открыть или сохранить файл'**
  String get ticketOpenFile;

  /// No description provided for @ticketPercent.
  ///
  /// In ru, this message translates to:
  /// **'Результат, %'**
  String get ticketPercent;

  /// No description provided for @ticketPercentInvalid.
  ///
  /// In ru, this message translates to:
  /// **'Введите число от 0 до 100.'**
  String get ticketPercentInvalid;

  /// No description provided for @ticketRemoveFile.
  ///
  /// In ru, this message translates to:
  /// **'Удалить вложение'**
  String get ticketRemoveFile;

  /// No description provided for @ticketComments.
  ///
  /// In ru, this message translates to:
  /// **'Комментарии'**
  String get ticketComments;

  /// No description provided for @ticketHistory.
  ///
  /// In ru, this message translates to:
  /// **'История'**
  String get ticketHistory;

  /// No description provided for @ticketWriteComment.
  ///
  /// In ru, this message translates to:
  /// **'Написать комментарий'**
  String get ticketWriteComment;

  /// No description provided for @ticketSend.
  ///
  /// In ru, this message translates to:
  /// **'Отправить'**
  String get ticketSend;

  /// No description provided for @ticketChangeStatus.
  ///
  /// In ru, this message translates to:
  /// **'Изменить статус'**
  String get ticketChangeStatus;

  /// No description provided for @ticketApplyStatus.
  ///
  /// In ru, this message translates to:
  /// **'Подтвердить'**
  String get ticketApplyStatus;

  /// No description provided for @ticketVerificationResult.
  ///
  /// In ru, this message translates to:
  /// **'Результат проверки'**
  String get ticketVerificationResult;

  /// No description provided for @ticketVerificationComment.
  ///
  /// In ru, this message translates to:
  /// **'Комментарий к результату'**
  String get ticketVerificationComment;

  /// No description provided for @ticketNoVerificationResult.
  ///
  /// In ru, this message translates to:
  /// **'Результат пока не внесён.'**
  String get ticketNoVerificationResult;

  /// No description provided for @ticketScore.
  ///
  /// In ru, this message translates to:
  /// **'Баллы'**
  String get ticketScore;

  /// No description provided for @ticketMaxScore.
  ///
  /// In ru, this message translates to:
  /// **'Максимум баллов'**
  String get ticketMaxScore;

  /// No description provided for @ticketScorePercent.
  ///
  /// In ru, this message translates to:
  /// **'Результат {percent}%'**
  String ticketScorePercent(String percent);

  /// No description provided for @ticketScoreInvalid.
  ///
  /// In ru, this message translates to:
  /// **'Введите неотрицательное число.'**
  String get ticketScoreInvalid;

  /// No description provided for @ticketStatusNew.
  ///
  /// In ru, this message translates to:
  /// **'Новая'**
  String get ticketStatusNew;

  /// No description provided for @ticketStatusReopened.
  ///
  /// In ru, this message translates to:
  /// **'Открыта повторно'**
  String get ticketStatusReopened;

  /// No description provided for @ticketStatusAssigned.
  ///
  /// In ru, this message translates to:
  /// **'Назначена'**
  String get ticketStatusAssigned;

  /// No description provided for @ticketStatusInProgress.
  ///
  /// In ru, this message translates to:
  /// **'В работе'**
  String get ticketStatusInProgress;

  /// No description provided for @ticketStatusDone.
  ///
  /// In ru, this message translates to:
  /// **'Выполнена'**
  String get ticketStatusDone;

  /// No description provided for @ticketStatusRejected.
  ///
  /// In ru, this message translates to:
  /// **'Отклонена'**
  String get ticketStatusRejected;

  /// No description provided for @ticketStatusClosed.
  ///
  /// In ru, this message translates to:
  /// **'Закрыта'**
  String get ticketStatusClosed;

  /// No description provided for @ticketStatusDuplicate.
  ///
  /// In ru, this message translates to:
  /// **'Дубликат'**
  String get ticketStatusDuplicate;

  /// No description provided for @staffWorkspace.
  ///
  /// In ru, this message translates to:
  /// **'Рабочий кабинет'**
  String get staffWorkspace;

  /// No description provided for @staffMeetings.
  ///
  /// In ru, this message translates to:
  /// **'Встречи'**
  String get staffMeetings;

  /// No description provided for @staffChecks.
  ///
  /// In ru, this message translates to:
  /// **'Проверки'**
  String get staffChecks;

  /// No description provided for @staffNoMeetings.
  ///
  /// In ru, this message translates to:
  /// **'Назначенных встреч пока нет.'**
  String get staffNoMeetings;

  /// No description provided for @staffNoChecks.
  ///
  /// In ru, this message translates to:
  /// **'Доступных заявок на проверку пока нет.'**
  String get staffNoChecks;

  /// No description provided for @staffMeetingsUnavailable.
  ///
  /// In ru, this message translates to:
  /// **'Модуль встреч недоступен на этом сервере.'**
  String get staffMeetingsUnavailable;

  /// No description provided for @staffMeetingUntil.
  ///
  /// In ru, this message translates to:
  /// **'До {date}'**
  String staffMeetingUntil(String date);

  /// No description provided for @staffJoinMeeting.
  ///
  /// In ru, this message translates to:
  /// **'Открыть встречу'**
  String get staffJoinMeeting;

  /// No description provided for @staffMeetingLinkFailed.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось открыть ссылку на встречу.'**
  String get staffMeetingLinkFailed;

  /// No description provided for @staffMeetingParticipant.
  ///
  /// In ru, this message translates to:
  /// **'Участник {number}'**
  String staffMeetingParticipant(int number);

  /// No description provided for @staffAttendance.
  ///
  /// In ru, this message translates to:
  /// **'Отметить посещение'**
  String get staffAttendance;

  /// No description provided for @staffAttended.
  ///
  /// In ru, this message translates to:
  /// **'Посетил'**
  String get staffAttended;

  /// No description provided for @staffNoShow.
  ///
  /// In ru, this message translates to:
  /// **'Не явился'**
  String get staffNoShow;

  /// No description provided for @staffScheduled.
  ///
  /// In ru, this message translates to:
  /// **'Запланирована'**
  String get staffScheduled;

  /// No description provided for @staffBooked.
  ///
  /// In ru, this message translates to:
  /// **'Записан'**
  String get staffBooked;

  /// No description provided for @staffCancelled.
  ///
  /// In ru, this message translates to:
  /// **'Отменена'**
  String get staffCancelled;

  /// No description provided for @staffCompleted.
  ///
  /// In ru, this message translates to:
  /// **'Завершена'**
  String get staffCompleted;

  /// No description provided for @staffUnknownStatus.
  ///
  /// In ru, this message translates to:
  /// **'Статус неизвестен'**
  String get staffUnknownStatus;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'ru'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'ru':
      return AppLocalizationsRu();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
