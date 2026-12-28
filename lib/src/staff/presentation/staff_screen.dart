import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sharix_mobile/generated/l10n/app_localizations.dart';
import 'package:sharix_mobile/src/auth/data/session_controller.dart';

class StaffScreen extends ConsumerWidget {
  const StaffScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final features =
        ref.watch(sessionControllerProvider).value?.manifest?.features;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          l10n.staffWorkspace,
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: 12),
        if (features?['appointments'] != false)
          Card(
            child: ListTile(
              leading: const Icon(Icons.event_outlined),
              title: Text(l10n.staffMeetings),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.push('/staff/meetings'),
            ),
          ),
        if (features?['verifications'] != false)
          Card(
            child: ListTile(
              leading: const Icon(Icons.fact_check_outlined),
              title: Text(l10n.staffChecks),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.push('/staff/checks'),
            ),
          ),
      ],
    );
  }
}
