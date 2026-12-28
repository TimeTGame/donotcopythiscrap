import 'package:sharix_mobile/generated/l10n/app_localizations.dart';

String orderActionLabel(AppLocalizations l10n, String action) {
  return switch (action.trim().toLowerCase().replaceAll('-', '_')) {
    'accept' => l10n.orderActionAccept,
    'prepare' => l10n.orderActionPrepare,
    'start' => l10n.orderActionStart,
    'finish' => l10n.orderActionFinish,
    'decline' || 'refuse' => l10n.orderActionDecline,
    'force_majeure' => l10n.orderActionForceMajeure,
    'cancel' => l10n.orderActionCancel,
    'book' => l10n.orderActionBook,
    'take' => l10n.orderActionTake,
    _ => l10n.orderActionConfirm,
  };
}
