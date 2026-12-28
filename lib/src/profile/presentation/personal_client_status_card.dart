import 'package:flutter/material.dart';

class PersonalClientStatusCard extends StatelessWidget {
  const PersonalClientStatusCard({
    super.key,
    required this.reason,
    required this.canActivateLocally,
    required this.accountUrl,
    required this.busy,
    required this.onActivate,
    required this.onOpenAccount,
    this.title = 'Личный профиль клиента',
  });

  final String title;
  final String reason;
  final bool canActivateLocally;
  final String accountUrl;
  final bool busy;
  final Future<void> Function()? onActivate;
  final Future<void> Function()? onOpenAccount;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.person_outline,
                color: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            reason.isEmpty ? 'Личный профиль клиента пока недоступен.' : reason,
          ),
          const SizedBox(height: 12),
          if (canActivateLocally)
            FilledButton.icon(
              onPressed: busy || onActivate == null ? null : onActivate,
              icon:
                  busy
                      ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                      : const Icon(Icons.person_add_alt_1_outlined),
              label: const Text('Стать личным клиентом'),
            )
          else if (accountUrl.isNotEmpty)
            OutlinedButton.icon(
              onPressed: busy || onOpenAccount == null ? null : onOpenAccount,
              icon: const Icon(Icons.open_in_browser),
              label: const Text('Открыть кабинет клиента'),
            ),
        ],
      ),
    ),
  );
}
