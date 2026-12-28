import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sharix_mobile/generated/l10n/app_localizations.dart';
import 'package:sharix_mobile/src/app/menu_policy.dart';
import 'package:sharix_mobile/src/auth/data/session_controller.dart';
import 'package:sharix_mobile/src/config/build_profile.dart';
import 'package:sharix_mobile/src/core/models/mobile_models.dart';
import 'package:sharix_mobile/src/core/presentation/service_logo.dart';
import 'package:sharix_mobile/src/core/presentation/terminology.dart';
import 'package:sharix_mobile/src/core/providers/core_providers.dart';
import 'package:sharix_mobile/src/profile/data/avatar_controller.dart';
import 'package:sharix_mobile/src/profile/presentation/personal_client_status_card.dart';
import 'package:sharix_mobile/src/profile/presentation/user_avatar.dart';
import 'package:url_launcher/url_launcher.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  bool _activatingClient = false;
  bool _avatarBusy = false;

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(buildProfileProvider);
    final l10n = AppLocalizations.of(context);
    final snapshot = ref.watch(sessionControllerProvider).value;
    final manifest = snapshot?.manifest;
    final bootstrap = snapshot?.bootstrap;
    if (snapshot?.authenticated != true ||
        manifest == null ||
        bootstrap == null) {
      return const Center(child: CircularProgressIndicator());
    }
    final client = bootstrap.client;
    final destinations =
        buildDestinations(
          profile,
          bootstrap,
          l10n,
          manifest,
        ).where((item) => item.path != '/').toList();
    return RefreshIndicator(
      onRefresh: () => ref.read(sessionControllerProvider.notifier).refresh(),
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  const ServiceLogo(size: 68),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          manifest.name,
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        if (manifest.description.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(manifest.description),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => context.push('/profile'),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Row(
                  children: [
                    UserAvatar(
                      displayName: bootstrap.user.displayName,
                      username: bootstrap.user.username,
                      radius: 28,
                      busy: _avatarBusy,
                      onTap: _pickAvatar,
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            bootstrap.user.displayName,
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            children: [
                              if (client.role)
                                Chip(
                                  label: Text(
                                    mobileTerm(manifest, l10n, 'client'),
                                  ),
                                ),
                              if (bootstrap.user.hasProviderRole)
                                Chip(
                                  label: Text(
                                    mobileTerm(manifest, l10n, 'executor'),
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right),
                  ],
                ),
              ),
            ),
          ),
          if (_showCustomerRoleHint(profile, client)) ...[
            const SizedBox(height: 12),
            _RoleHintCard(
              icon: Icons.person_add_alt_outlined,
              title: 'Личные заказы пока недоступны',
              text:
                  'У пользователя нет роли для личных заказов в этом Сервисе. Корпоративные возможности, если они назначены, остаются доступными.',
              accountUrl: manifest.accountUrl,
            ),
          ] else if (_showPersonalClientStatus(profile, client)) ...[
            const SizedBox(height: 12),
            PersonalClientStatusCard(
              reason: client.reason,
              canActivateLocally: client.canActivateLocally,
              accountUrl:
                  client.accountUrl.isEmpty
                      ? manifest.accountUrl
                      : client.accountUrl,
              busy: _activatingClient,
              onActivate: _activatePersonalClient,
              onOpenAccount:
                  () => _open(
                    client.accountUrl.isEmpty
                        ? manifest.accountUrl
                        : client.accountUrl,
                  ),
            ),
          ],
          if (_showProviderHint(profile, bootstrap)) ...[
            const SizedBox(height: 12),
            _RoleHintCard(
              icon: Icons.badge_outlined,
              title: 'Возможности исполнителя пока недоступны',
              text:
                  'Перейдите в личный кабинет сервиса, чтобы настроить профиль исполнителя и отправить необходимые заявки.',
              accountUrl: manifest.accountUrl,
            ),
          ],
          const SizedBox(height: 12),
          Text(
            'Доступные действия',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 260,
              mainAxisExtent: 126,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
            ),
            itemCount: destinations.length,
            itemBuilder: (context, index) {
              final item = destinations[index];
              return Card(
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () => context.go(item.path),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          item.icon,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                        const Spacer(),
                        Text(
                          item.label,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Future<void> _pickAvatar() async {
    if (_avatarBusy) return;
    setState(() => _avatarBusy = true);
    try {
      final changed =
          await ref.read(avatarControllerProvider).pickAndUploadFromGallery();
      if (changed && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context).avatarUpdated)),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.toString())));
      }
    } finally {
      if (mounted) setState(() => _avatarBusy = false);
    }
  }

  bool _showCustomerRoleHint(
    BuildProfile profile,
    PersonalClientContext client,
  ) => !client.role && profile.application.topology.supportsCustomer;

  bool _showPersonalClientStatus(
    BuildProfile profile,
    PersonalClientContext client,
  ) =>
      client.role &&
      !client.orderAvailable &&
      profile.application.topology.supportsCustomer;

  bool _showProviderHint(BuildProfile profile, MobileBootstrap bootstrap) =>
      !bootstrap.user.hasProviderRole &&
      profile.application.topology.supportsProvider;

  Future<void> _activatePersonalClient() async {
    if (_activatingClient) return;
    final bootstrap = ref.read(sessionControllerProvider).value?.bootstrap;
    if (bootstrap == null) return;
    setState(() => _activatingClient = true);
    try {
      await ref
          .read(clientProfileRepositoryProvider)
          .activate(fallback: bootstrap.client);
      await ref.read(sessionControllerProvider.notifier).refresh();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Личный профиль клиента создан.')),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.toString())));
      }
    } finally {
      if (mounted) setState(() => _activatingClient = false);
    }
  }

  Future<void> _open(String source) async {
    final uri = Uri.tryParse(source);
    if (uri == null ||
        !await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Не удалось открыть личный кабинет.')),
        );
      }
    }
  }
}

class _RoleHintCard extends StatelessWidget {
  const _RoleHintCard({
    required this.icon,
    required this.title,
    required this.text,
    required this.accountUrl,
  });

  final IconData icon;
  final String title;
  final String text;
  final String accountUrl;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: Theme.of(context).colorScheme.primary),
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
          Text(text),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: accountUrl.isEmpty ? null : () => _open(accountUrl),
            icon: const Icon(Icons.open_in_browser),
            label: const Text('Открыть личный кабинет'),
          ),
        ],
      ),
    ),
  );

  Future<void> _open(String source) async {
    final uri = Uri.tryParse(source);
    if (uri == null) return;
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }
}
