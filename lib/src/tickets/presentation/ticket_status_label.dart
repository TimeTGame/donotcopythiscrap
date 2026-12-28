import 'package:sharix_mobile/generated/l10n/app_localizations.dart';

String ticketStatusLabel(int code, String serverLabel, AppLocalizations l10n) =>
    switch (code) {
      111 => l10n.ticketStatusNew,
      110 => l10n.ticketStatusReopened,
      121 => l10n.ticketStatusAssigned,
      131 => l10n.ticketStatusInProgress,
      141 => l10n.ticketStatusDone,
      149 => l10n.ticketStatusRejected,
      151 => l10n.ticketStatusClosed,
      159 => l10n.ticketStatusDuplicate,
      _ => serverLabel,
    };
