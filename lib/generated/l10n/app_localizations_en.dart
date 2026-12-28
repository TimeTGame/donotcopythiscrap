// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'ShariX';

  @override
  String get login => 'Sign in';

  @override
  String get logout => 'Sign out';

  @override
  String get orderChatsTitle => 'Order chats';

  @override
  String get orderChatsEmpty =>
      'No user chat rooms are ready for this order yet.';

  @override
  String orderChatNotReady(String roomType) {
    return 'Order chat “$roomType” is not ready on the server yet.';
  }

  @override
  String get orderActionAwaitingHandler =>
      'The handler has not requested this action yet. Wait for the order to refresh and try again.';

  @override
  String get avatarUpdated => 'Profile photo updated.';

  @override
  String get providerGapMixedTooltip =>
      'Active offers use different Gap values.';

  @override
  String get legalLinkOpenFailed =>
      'Could not open the link in the external browser.';

  @override
  String get invalidOrderNumber =>
      'Invalid order number. Open the order again from the list.';

  @override
  String get backToHome => 'Home';

  @override
  String get orderActionAccept => 'Accept';

  @override
  String get orderActionPrepare => 'Prepare';

  @override
  String get orderActionStart => 'Start';

  @override
  String get orderActionFinish => 'Finish';

  @override
  String get orderActionDecline => 'Decline';

  @override
  String get orderActionForceMajeure => 'Report a problem';

  @override
  String get orderActionCancel => 'Cancel';

  @override
  String get orderActionBook => 'Book';

  @override
  String get orderActionTake => 'Take order';

  @override
  String get orderActionConfirm => 'Confirm';

  @override
  String get orderActualFinish => 'Actual finish';

  @override
  String get ratingDialogTitle => 'Order rating';

  @override
  String get ratingCommentLabel => 'Comment';

  @override
  String get ratingCancel => 'Cancel';

  @override
  String get ratingSubmit => 'Submit';

  @override
  String get ratingSubmitted => 'Rating submitted.';

  @override
  String get ratingOptionsUnavailable =>
      'The server did not return rating options. Refresh the order and try again.';

  @override
  String serverErrorStatus(int statusCode) {
    return 'Could not load data: server error $statusCode.';
  }

  @override
  String get orderPaymentActionRequiredTitle => 'Payment action required';

  @override
  String get orderBindCardRequiredMessage =>
      'Bind a bank card to continue the order. The order will resume automatically after the card is bound successfully.';

  @override
  String get orderBindCardButton => 'Bind card';

  @override
  String get orderWaitingClientActionMessage =>
      'Waiting for the client to complete a required action before the order can continue.';

  @override
  String get notificationsTitle => 'Notifications';

  @override
  String get notificationsReadAll => 'Mark all read';

  @override
  String notificationsUnreadCount(int count) {
    return '$count unread';
  }

  @override
  String get notificationsAll => 'All';

  @override
  String get notificationsUnread => 'Unread';

  @override
  String get notificationsNoneUnread => 'No unread notifications.';

  @override
  String get notificationsNone => 'No notifications yet.';

  @override
  String get notificationsXmppConnected => 'XMPP connected';

  @override
  String get notificationsXmppConnecting => 'XMPP connecting';

  @override
  String get notificationsXmppDisconnected => 'XMPP disconnected';

  @override
  String get appSettingsTitle => 'App settings';

  @override
  String get appSettingsNotificationsSubtitle =>
      'Theme, language, sound and vibration';

  @override
  String get appSettingsAppearanceTitle => 'Appearance';

  @override
  String get appSettingsAppearanceDescription =>
      'Light and dark themes use colors supplied by the current service.';

  @override
  String get appSettingsLanguageTitle => 'Language';

  @override
  String get appSettingsLanguageDescription =>
      'Use the language supplied by the Service or choose the app language explicitly.';

  @override
  String get languageServiceDefault => 'Service language';

  @override
  String get languageRussian => 'Русский';

  @override
  String get languageEnglish => 'English';

  @override
  String get themeSystem => 'Follow system';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get appSettingsAttentionTitle => 'Order action signals';

  @override
  String get appSettingsAttentionDescription =>
      'Attention signals are used for active-order actions. An offer to accept an order uses a longer repeating signal; other reminders use a short signal.';

  @override
  String get attentionSound => 'Sound';

  @override
  String get attentionVibration => 'Vibration';

  @override
  String get attentionOff => 'No signal';

  @override
  String get editUserData => 'Edit user data';

  @override
  String get editUserDataSubtitle => 'Open the service personal account';

  @override
  String get accountOpenFailed => 'Could not open the personal account.';

  @override
  String get orderActionConfirmTitle => 'Confirm action';

  @override
  String orderActionConfirmMessage(String action, int orderId) {
    return '$action for order #$orderId? This action may not be reversible after it is sent.';
  }

  @override
  String get orderActionConfirmCancel => 'Do not proceed';

  @override
  String get orderActionsTitle => 'Order actions';

  @override
  String get notificationsRefresh => 'Refresh';

  @override
  String get notificationsLoadFailed =>
      'Could not load notification history. Check the XMPP connection.';

  @override
  String get orderExecutionTitle => 'Order execution';

  @override
  String get orderExecutionOpen => 'Execution stages';

  @override
  String get orderExecutionModeFixed => 'Fixed plan';

  @override
  String get orderExecutionModeCatalog => 'Stage catalog';

  @override
  String get orderExecutionModeDynamic => 'Dynamic plan';

  @override
  String get orderExecutionInitialTitle => 'Execution stages';

  @override
  String get orderExecutionInitialConfigurableReorderHelp =>
      'Choose the initial stages and their order. The server validates the final selection.';

  @override
  String get orderExecutionInitialConfigurableHelp =>
      'Choose the initial stages allowed by the server.';

  @override
  String get orderExecutionInitialServerControlledHelp =>
      'The server determines the initial stages for this service.';

  @override
  String get orderExecutionUnavailable =>
      'The execution-stage policy is configured but currently unavailable.';

  @override
  String get orderExecutionInitialEmpty => 'No initial stages selected.';

  @override
  String get orderExecutionAddCustomStage => 'Custom stage';

  @override
  String get orderExecutionCustomDialogTitle => 'Add custom stage';

  @override
  String get orderExecutionCustomTitle => 'Stage title';

  @override
  String get orderExecutionCustomDescription => 'Description';

  @override
  String get orderExecutionBlocksCompletion => 'Blocks order completion';

  @override
  String get orderExecutionCancel => 'Cancel';

  @override
  String get orderExecutionAdd => 'Add';

  @override
  String get orderExecutionRequiredStage => 'Required stage';

  @override
  String get orderExecutionMoveUp => 'Move up';

  @override
  String get orderExecutionMoveDown => 'Move down';

  @override
  String get orderExecutionRemove => 'Remove';

  @override
  String get orderExecutionNotConfigured =>
      'Execution stages are not configured for this order.';

  @override
  String get orderExecutionNotInitialized =>
      'The execution workspace has not been initialized yet. Refresh after the order is created completely.';

  @override
  String get orderExecutionNoStages => 'There are no visible execution stages.';

  @override
  String get orderExecutionRefresh => 'Refresh';

  @override
  String get orderExecutionCompletionAllowed =>
      'The order may be completed when the lifecycle allows it.';

  @override
  String get orderExecutionCompletionBlocked =>
      'Order completion is blocked by unfinished required stages.';

  @override
  String get orderExecutionStatusPending => 'Pending';

  @override
  String get orderExecutionStatusCompleted => 'Completed';

  @override
  String get orderExecutionChecklist => 'Checklist';

  @override
  String get orderExecutionComplete => 'Complete stage';

  @override
  String get orderExecutionReopen => 'Reopen stage';

  @override
  String get orderExecutionSetBlocking => 'Change completion blocking';

  @override
  String get orderExecutionComment => 'Comment';

  @override
  String get orderExecutionCommentHint => 'Write a comment for this stage';

  @override
  String get orderExecutionAddComment => 'Add comment';

  @override
  String get orderExecutionChecklistComplete => 'Complete';

  @override
  String get orderExecutionChecklistReopen => 'Reopen';

  @override
  String get orderExecutionChecklistSkip => 'Skip';

  @override
  String get orderExecutionTimeline => 'Execution timeline';

  @override
  String get orderExecutionAddStage => 'Add stage';

  @override
  String get orderExecutionPlace => 'Stage place';

  @override
  String get orderExecutionArtifacts => 'Artifacts';

  @override
  String get orderExecutionCorrespondence => 'Correspondence';

  @override
  String get orderExecutionAdditionalCosts => 'Additional costs';

  @override
  String get orderApproximateLocationTitle => 'Use an approximate address';

  @override
  String get orderApproximateLocationHelp =>
      'Only the place description will be sent; precise planned coordinates are not stored.';

  @override
  String get additionalSpendingTitle => 'Additional expenses';

  @override
  String get additionalSpendingPolicy => 'Expense permission';

  @override
  String get additionalSpendingPurchasesAllowed => 'Allow provider purchases';

  @override
  String get additionalSpendingRelatedAllowed =>
      'Allow provider related services';

  @override
  String get additionalSpendingUnlimited => 'Unlimited';

  @override
  String get additionalSpendingLimit => 'Limit';

  @override
  String get additionalSpendingImpactHelp =>
      'Confirmed additional expenses increase the order total according to server payment rules.';

  @override
  String get additionalSpendingSave => 'Save';

  @override
  String get additionalSpendingEditPolicy => 'Edit permission';

  @override
  String get additionalSpendingConfirmed => 'Confirmed';

  @override
  String get additionalSpendingIncluded => 'Included';

  @override
  String get additionalSpendingRemaining => 'Remaining';

  @override
  String get additionalSpendingNoLimit => 'Unlimited';

  @override
  String get additionalSpendingAddExpense => 'Add expense';

  @override
  String get additionalSpendingDraft => 'Draft';

  @override
  String get additionalSpendingConfirmedState => 'Confirmed';

  @override
  String get additionalSpendingPurchaseTitle => 'Title';

  @override
  String get additionalSpendingPurchaseDescription => 'Description';

  @override
  String get additionalSpendingPurchaseAmount => 'Amount';

  @override
  String get additionalSpendingCreateDraft => 'Save draft';

  @override
  String get additionalSpendingProofs => 'Proofs';

  @override
  String get additionalSpendingAddProof => 'Add proof';

  @override
  String get additionalSpendingTakePhoto => 'Take receipt photo';

  @override
  String get additionalSpendingPickImage => 'Choose image';

  @override
  String get additionalSpendingPickFile => 'Choose file';

  @override
  String get additionalSpendingConfirm => 'Confirm expense';

  @override
  String get additionalSpendingCancelDraft => 'Cancel draft';

  @override
  String get additionalSpendingNoPurchases => 'No expenses yet.';

  @override
  String get additionalSpendingProofRequired =>
      'Upload a receipt or another document before confirming this expense.';

  @override
  String get additionalSpendingPolicyUpdateFailed =>
      'The order was created, but the additional-expense permission could not be saved. You can configure it from the order details.';

  @override
  String get additionalSpendingMainService => 'Main service';

  @override
  String get additionalSpendingExpenses => 'Additional expenses';

  @override
  String get additionalSpendingProcessingFee =>
      'Additional expense processing fee';

  @override
  String get additionalSpendingTotalPayable => 'Total payable';

  @override
  String get additionalSpendingProviderReward => 'Main service reward';

  @override
  String get additionalSpendingProviderReimbursement =>
      'Confirmed expense reimbursement';

  @override
  String get additionalSpendingPaymentBreakdown => 'Payment breakdown';

  @override
  String get additionalSpendingStageExpense => 'Add stage expense';

  @override
  String get additionalSpendingRefresh => 'Refresh';

  @override
  String get additionalSpendingAllowed => 'allowed';

  @override
  String get additionalSpendingForbidden => 'forbidden';

  @override
  String get additionalSpendingPolicyDisabled =>
      'Additional expenses are not allowed.';

  @override
  String get termServiceCategorySingular => 'Service category';

  @override
  String get termServiceCategoryPlural => 'Service categories';

  @override
  String get termServiceCategoryGenitiveSingular => 'Service category';

  @override
  String get termServiceCategoryGenitivePlural => 'Service categories';

  @override
  String get termTariffSingular => 'Tariff';

  @override
  String get termTariffPlural => 'Tariffs';

  @override
  String get termTariffGenitiveSingular => 'Tariff';

  @override
  String get termTariffGenitivePlural => 'Tariffs';

  @override
  String get termExecutorSingular => 'Executor';

  @override
  String get termExecutorPlural => 'Executors';

  @override
  String get termExecutorGenitiveSingular => 'Executor';

  @override
  String get termExecutorGenitivePlural => 'Executors';

  @override
  String get termClientSingular => 'Client';

  @override
  String get termClientPlural => 'Clients';

  @override
  String get termClientGenitiveSingular => 'Client';

  @override
  String get termClientGenitivePlural => 'Clients';

  @override
  String get termPartnerSingular => 'Partner';

  @override
  String get termPartnerPlural => 'Partners';

  @override
  String get termPartnerGenitiveSingular => 'Partner';

  @override
  String get termPartnerGenitivePlural => 'Partners';

  @override
  String get termCompanySingular => 'Company';

  @override
  String get termCompanyPlural => 'Companies';

  @override
  String get termCompanyGenitiveSingular => 'Company';

  @override
  String get termCompanyGenitivePlural => 'Companies';

  @override
  String get termCorporateClientSingular => 'Corporate client';

  @override
  String get termCorporateClientPlural => 'Corporate clients';

  @override
  String get termCorporateClientGenitiveSingular => 'Corporate client';

  @override
  String get termCorporateClientGenitivePlural => 'Corporate clients';

  @override
  String get termServiceOfferSingular => 'Service offer';

  @override
  String get termServiceOfferPlural => 'Service offers';

  @override
  String get termServiceOfferGenitiveSingular => 'Service offer';

  @override
  String get termServiceOfferGenitivePlural => 'Service offers';

  @override
  String get termRecipientSingular => 'Recipient';

  @override
  String get termRecipientPlural => 'Recipients';

  @override
  String get termRecipientGenitiveSingular => 'Recipient';

  @override
  String get termRecipientGenitivePlural => 'Recipients';

  @override
  String get termServiceSingular => 'Service';

  @override
  String get termServicePlural => 'Services';

  @override
  String get termServiceGenitiveSingular => 'Service';

  @override
  String get termServiceGenitivePlural => 'Services';

  @override
  String get termMetaserviceSingular => 'Metaservice';

  @override
  String get termMetaservicePlural => 'Metaservices';

  @override
  String get termMetaserviceGenitiveSingular => 'Metaservice';

  @override
  String get termMetaserviceGenitivePlural => 'Metaservices';

  @override
  String get termResourceSingular => 'Resource';

  @override
  String get termResourcePlural => 'Resources';

  @override
  String get termResourceGenitiveSingular => 'Resource';

  @override
  String get termResourceGenitivePlural => 'Resources';

  @override
  String get termTariffTypeSingular => 'Tariff type';

  @override
  String get termTariffTypePlural => 'Tariff types';

  @override
  String get termTariffTypeGenitiveSingular => 'Tariff type';

  @override
  String get termTariffTypeGenitivePlural => 'Tariff types';

  @override
  String get termServiceItemSingular => 'Service';

  @override
  String get termServiceItemPlural => 'Services';

  @override
  String get termServiceItemGenitiveSingular => 'Service';

  @override
  String get termServiceItemGenitivePlural => 'Services';

  @override
  String get orderCreatePrefillCategoryMissing =>
      'Could not resolve the preselected service category.';

  @override
  String get orderCreatePrefillCategoryUnavailable =>
      'The preselected category is not available in the current order context.';

  @override
  String get orderCreatePrefillTariffMissing =>
      'Could not resolve the preselected tariff.';

  @override
  String get orderCreatePrefillTariffUnavailable =>
      'The preselected tariff is not available in the current order context.';

  @override
  String get orderCreatePrefillProviderUnavailable =>
      'The preselected executor is not available for the selected tariff.';

  @override
  String get orderCreatePrefillProviderResourceMismatch =>
      'The preselected executor does not belong to the offer resource.';

  @override
  String get orderCreatePrefillProviderRequiredForResource =>
      'Select an executor for the offer resource.';

  @override
  String get orderSavedAddressMissingCoordinates =>
      'The saved address has no coordinates.';

  @override
  String get orderLocationAutoFailed =>
      'Could not determine your location. Select the address manually.';

  @override
  String get orderLocationFailed =>
      'Could not get your location. Check the permission and select the address manually.';

  @override
  String get orderScheduleStartRequired =>
      'Specify the order start date and time.';

  @override
  String get orderScheduleStartPast => 'The start time cannot be in the past.';

  @override
  String get orderScheduleFinishRequired => 'Specify the desired finish time.';

  @override
  String get orderScheduleFinishAfterStart =>
      'The desired finish must be later than the start.';

  @override
  String get orderPersonalClientProfileCreated =>
      'Personal client profile created.';

  @override
  String get orderPersonalClientCabinetOpenFailed =>
      'Could not open the client workspace.';

  @override
  String get orderPrefillFixMismatch =>
      'Fix the incompatible prefilled parameters.';

  @override
  String get orderRequestedDurationLabel => 'Order duration';

  @override
  String get orderRequestedDurationHelp =>
      'Enter the duration of this order in the unit configured by the tariff. It is separate from quantity, price and the contractual term.';

  @override
  String get orderRequestedDurationRequired => 'Enter the order duration.';

  @override
  String get orderRequestedDurationInvalid =>
      'Enter a positive number with up to 7 digits before and 2 digits after the decimal point.';

  @override
  String get orderRequestedDurationCalendarInteger =>
      'Months and years must be whole numbers.';

  @override
  String get orderRequestedDurationDetail => 'Requested duration';

  @override
  String get orderQuantityRequired => 'Enter the quantity.';

  @override
  String get orderQuantityPrecision =>
      'Use up to 9 digits before and 3 digits after the decimal point.';

  @override
  String get orderQuantityPositive => 'Quantity must be greater than zero.';

  @override
  String get orderNotDetermined => 'Not determined';

  @override
  String get orderCreateTitle => 'New order';

  @override
  String get orderPrefillLockedTitle => 'Some details are already set';

  @override
  String get orderPrefillLockedHelp =>
      'Locked fields come from the selected offer or previous screen and cannot be edited.';

  @override
  String get commonRetry => 'Retry';

  @override
  String get orderTypeLabel => 'Order type';

  @override
  String get orderPersonalType => 'Personal order';

  @override
  String get orderCorporateType => 'Corporate order';

  @override
  String get orderChooseOrganization => 'Select an organization';

  @override
  String orderChooseValue(String value) {
    return 'Select $value';
  }

  @override
  String get orderQuantityLabel => 'Quantity';

  @override
  String get orderQuantityHelp => 'Number of service units';

  @override
  String get orderLockedPrefillDefault =>
      'Set by the previous screen or offer.';

  @override
  String orderLockedPrefillResource(int resourceId) {
    return 'Set by the offer · resource #$resourceId.';
  }

  @override
  String get orderPrefillInvalidTitle =>
      'The supplied parameters cannot be used';

  @override
  String get orderCheckParametersTitle => 'Check the order parameters';

  @override
  String get orderTitleLabel => 'Order title';

  @override
  String get orderTitleRequired => 'Enter a title';

  @override
  String get orderStartPlace => 'Start location';

  @override
  String get orderFinishSamePlaceTitle => 'Finish at the same place';

  @override
  String get orderFinishSamePlaceYes =>
      'The finish location is the same as the start location.';

  @override
  String get orderFinishSamePlaceNo => 'Specify a separate finish location.';

  @override
  String get orderFinishPlace => 'Finish location';

  @override
  String get commonComment => 'Comment';

  @override
  String get orderPlaceAction => 'Place order';

  @override
  String get orderSaveDraftAction => 'Save draft';

  @override
  String get orderScheduleTitle => 'Schedule';

  @override
  String get orderScheduleNow => 'Now';

  @override
  String get orderScheduleScheduled => 'Scheduled';

  @override
  String get orderScheduleStart => 'Order start';

  @override
  String get orderScheduleIncludeFinish => 'Specify a desired finish';

  @override
  String get orderScheduleFinishHelp =>
      'The executor will see the desired order finish time.';

  @override
  String get orderScheduleFinish => 'Desired finish';

  @override
  String get orderScheduleLocked => 'Locked schedule fields cannot be changed.';

  @override
  String get orderSchedulePickDateTime => 'Select date and time';

  @override
  String orderDetailOrderService(int orderId, String serviceName) {
    return 'Order #$orderId • $serviceName';
  }

  @override
  String get orderDetailStartLocation => 'Start';

  @override
  String get orderDetailFinishLocation => 'Finish';

  @override
  String get orderDetailNotSpecified => 'Not specified';

  @override
  String get orderDetailTimeStart => 'Scheduled start';

  @override
  String get orderDetailRequestedFinish => 'Desired finish';

  @override
  String get orderDetailPredictedFinish => 'Predicted finish';

  @override
  String get orderDetailOrganization => 'Organization';

  @override
  String get orderDetailPrice => 'Price';

  @override
  String orderDetailPriceValue(String price) {
    return 'RUB $price';
  }

  @override
  String get orderDetailMap => 'Map';

  @override
  String get orderDetailChats => 'Chats';

  @override
  String get orderDetailPay => 'Pay';

  @override
  String get orderDetailRate => 'Rate';

  @override
  String get orderDetailProgress => 'Order progress';

  @override
  String get orderDetailTerms => 'Order terms';

  @override
  String get orderDetailActionRequired => 'Action required';

  @override
  String get orderPaymentUrlMissing =>
      'The server did not return a payment URL';

  @override
  String get orderLocationUnavailable => 'Location is unavailable';

  @override
  String get durationUnitMinutes => 'minutes';

  @override
  String get durationUnitHours => 'hours';

  @override
  String get durationUnitDays => 'days';

  @override
  String get durationUnitWeeks => 'weeks';

  @override
  String get durationUnitMonths => 'months';

  @override
  String get durationUnitYears => 'years';

  @override
  String get orderProviderRequirementsTitle =>
      'Additional provider requirements';

  @override
  String get orderProviderRequirementsHelp =>
      'You can add only optional provider requirements preconfigured for this service context. Selected items become mandatory for this order.';

  @override
  String get orderProviderRequirementsEffectiveHelp =>
      'These are the effective provider requirements for this order, including inherited rules and the order-specific additions.';

  @override
  String get orderProviderRequirementOrderDelta => 'Added for this order';

  @override
  String get orderProviderRequirementSatisfied => 'Satisfied';

  @override
  String get orderProviderRequirementRequired => 'Required';

  @override
  String get orderProviderRequirementsInherited => 'Inherited';

  @override
  String get orderProviderRequirementsDelta => 'Added for this order';

  @override
  String get orderProviderRequirementsEffective => 'Effective requirements';

  @override
  String get orderProviderRequirementNotEvaluated => 'Not evaluated';

  @override
  String get activeOrderCompletedOffersHint =>
      'The active order is complete. Check available offers.';

  @override
  String get supportTitle => 'Support';

  @override
  String get supportTickets => 'Tickets';

  @override
  String get supportRefresh => 'Refresh';

  @override
  String get supportRooms => 'Rooms';

  @override
  String get supportRoomsEmpty => 'No rooms are available yet.';

  @override
  String get supportConversations => 'Active conversations';

  @override
  String get supportConversationsEmpty => 'No direct conversations yet.';

  @override
  String get supportDiagnostics => 'Diagnostics';

  @override
  String get supportDiagnosticsEmpty => 'No handler events yet.';

  @override
  String get supportChatUnavailable => 'XMPP support is unavailable.';

  @override
  String get supportChatConnected => 'XMPP connected';

  @override
  String get supportChatError => 'XMPP connection failed';

  @override
  String get supportChatConnecting => 'Connecting to XMPP…';

  @override
  String supportYourMessage(String message) {
    return 'You: $message';
  }

  @override
  String get ticketMine => 'Mine';

  @override
  String get ticketCreatedByMe => 'Created by me';

  @override
  String get ticketAccessible => 'All accessible';

  @override
  String get ticketEmpty => 'There are no tickets in this section yet.';

  @override
  String get ticketSectionEmpty => 'Nothing here yet.';

  @override
  String ticketNumber(int id) {
    return 'Ticket #$id';
  }

  @override
  String ticketDue(String date) {
    return 'Due $date';
  }

  @override
  String get ticketLoadMore => 'Load more';

  @override
  String get ticketAttach => 'Add file';

  @override
  String get ticketAttachments => 'Attachments';

  @override
  String get ticketFileTooLarge => 'The file must be no larger than 5 MB.';

  @override
  String get ticketFileOpenFailed => 'Could not open the file.';

  @override
  String get ticketOpenFile => 'Open or save file';

  @override
  String get ticketPercent => 'Result, %';

  @override
  String get ticketPercentInvalid => 'Enter a number from 0 to 100.';

  @override
  String get ticketRemoveFile => 'Remove attachment';

  @override
  String get ticketComments => 'Comments';

  @override
  String get ticketHistory => 'History';

  @override
  String get ticketWriteComment => 'Write a comment';

  @override
  String get ticketSend => 'Send';

  @override
  String get ticketChangeStatus => 'Change status';

  @override
  String get ticketApplyStatus => 'Confirm';

  @override
  String get ticketVerificationResult => 'Verification result';

  @override
  String get ticketVerificationComment => 'Result comment';

  @override
  String get ticketNoVerificationResult => 'No result has been recorded yet.';

  @override
  String get ticketScore => 'Score';

  @override
  String get ticketMaxScore => 'Maximum score';

  @override
  String ticketScorePercent(String percent) {
    return 'Result $percent%';
  }

  @override
  String get ticketScoreInvalid => 'Enter a non-negative number.';

  @override
  String get ticketStatusNew => 'New';

  @override
  String get ticketStatusReopened => 'Reopened';

  @override
  String get ticketStatusAssigned => 'Assigned';

  @override
  String get ticketStatusInProgress => 'In progress';

  @override
  String get ticketStatusDone => 'Done';

  @override
  String get ticketStatusRejected => 'Rejected';

  @override
  String get ticketStatusClosed => 'Closed';

  @override
  String get ticketStatusDuplicate => 'Duplicate';

  @override
  String get staffWorkspace => 'Staff workspace';

  @override
  String get staffMeetings => 'Meetings';

  @override
  String get staffChecks => 'Verifications';

  @override
  String get staffNoMeetings => 'There are no assigned meetings yet.';

  @override
  String get staffNoChecks =>
      'There are no accessible verification tickets yet.';

  @override
  String get staffMeetingsUnavailable =>
      'The meetings module is unavailable on this server.';

  @override
  String staffMeetingUntil(String date) {
    return 'Until $date';
  }

  @override
  String get staffJoinMeeting => 'Join meeting';

  @override
  String get staffMeetingLinkFailed => 'Could not open the meeting link.';

  @override
  String staffMeetingParticipant(int number) {
    return 'Participant $number';
  }

  @override
  String get staffAttendance => 'Mark attendance';

  @override
  String get staffAttended => 'Attended';

  @override
  String get staffNoShow => 'No show';

  @override
  String get staffScheduled => 'Scheduled';

  @override
  String get staffBooked => 'Booked';

  @override
  String get staffCancelled => 'Cancelled';

  @override
  String get staffCompleted => 'Completed';

  @override
  String get staffUnknownStatus => 'Unknown status';
}
