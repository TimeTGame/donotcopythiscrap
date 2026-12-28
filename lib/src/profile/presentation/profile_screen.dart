import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sharix_mobile/generated/l10n/app_localizations.dart';
import 'package:sharix_mobile/src/auth/data/session_controller.dart';
import 'package:sharix_mobile/src/core/providers/core_providers.dart';
import 'package:sharix_mobile/src/customer_settings/models/customer_settings_models.dart';
import 'package:sharix_mobile/src/location/data/order_location_controller.dart';
import 'package:sharix_mobile/src/messaging/data/messaging_controller.dart';
import 'package:sharix_mobile/src/profile/data/avatar_controller.dart';
import 'package:sharix_mobile/src/profile/presentation/user_avatar.dart';
import 'package:sharix_mobile/src/push/data/push_providers.dart';
import 'package:url_launcher/url_launcher.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  bool _loggingOut = false;
  bool _avatarBusy = false;

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(sessionControllerProvider).value;
    final bootstrap = session?.bootstrap;
    final manifest = session?.manifest;
    if (session == null ||
        session.authenticated != true ||
        bootstrap == null ||
        manifest == null) {
      return const Center(child: CircularProgressIndicator());
    }
    final user = bootstrap.user;
    final accountUrl = manifest.accountUrl.trim();
    final profile = ref.watch(buildProfileProvider);
    final constructorEnabled =
        profile.features.constructor &&
        manifest.features['constructor'] == true;
    final customerSettingsEnabled = customerOrderSettingsAvailable(
      profile: profile,
      manifest: manifest,
      bootstrap: bootstrap,
    );
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Center(
          child: UserAvatar(
            displayName: user.displayName,
            username: user.username,
            radius: 40,
            busy: _avatarBusy,
            onTap: _pickAvatar,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          user.displayName,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        Text(user.phone, textAlign: TextAlign.center),
        const SizedBox(height: 20),
        ListTile(
          leading: const Icon(Icons.settings_outlined),
          title: Text(AppLocalizations.of(context).appSettingsTitle),
          subtitle: Text(
            AppLocalizations.of(context).appSettingsNotificationsSubtitle,
          ),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => context.push('/profile/app-settings'),
        ),
        ListTile(
          leading: const Icon(Icons.manage_accounts_outlined),
          title: Text(AppLocalizations.of(context).editUserData),
          subtitle: Text(AppLocalizations.of(context).editUserDataSubtitle),
          trailing: const Icon(Icons.open_in_new),
          enabled: accountUrl.isNotEmpty,
          onTap: accountUrl.isEmpty ? null : () => _openAccount(accountUrl),
        ),
        if (customerSettingsEnabled)
          ListTile(
            leading: const Icon(Icons.tune_outlined),
            title: const Text('Настройки заказов'),
            subtitle: const Text(
              'Частые адреса и предпочтительные исполнители',
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push('/customer-settings'),
          ),
        if (constructorEnabled)
          ListTile(
            leading: const Icon(Icons.badge_outlined),
            title: const Text('Профессиональные данные'),
            subtitle: const Text('Профили, документы и ресурсы исполнителя'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push('/profile/extensions'),
          ),
        if (manifest.features['legal_documents'] == true)
          ListTile(
            leading: const Icon(Icons.assignment_ind_outlined),
            title: const Text('Мои соглашения'),
            subtitle: const Text(
              'Документы, применимые к ролям текущего пользователя',
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push('/profile/legal'),
          ),
        ListTile(
          leading: const Icon(Icons.info_outline),
          title: const Text('UID'),
          subtitle: Text(user.username),
        ),
        ListTile(
          leading: const Icon(Icons.email_outlined),
          title: const Text('Email'),
          subtitle: Text(user.email.isEmpty ? 'Не указан' : user.email),
        ),
        const SizedBox(height: 16),
        OutlinedButton.icon(
          onPressed: _loggingOut ? null : _logout,
          icon:
              _loggingOut
                  ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                  : const Icon(Icons.logout),
          label: Text(_loggingOut ? 'Выход…' : 'Выйти'),
        ),
      ],
    );
  }

  Future<void> _openAccount(String source) async {
    final uri = Uri.tryParse(source);
    if (uri == null ||
        !await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context).accountOpenFailed),
          ),
        );
      }
    }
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

  Future<void> _logout() async {
    if (_loggingOut) return;
    setState(() => _loggingOut = true);

    final storage = ref.read(secureStorageProvider);
    final token = await storage.readApiToken();

    // Native XMPP logout may never complete on a broken connection. Stop
    // background services without making them a prerequisite for local logout.
    unawaited(
      _bestEffort(
        () => ref
            .read(orderLocationSharingControllerProvider.notifier)
            .stopAll(notify: false),
      ),
    );
    unawaited(
      _bestEffort(
        () => ref.read(messagingControllerProvider.notifier).disconnect(),
      ),
    );

    // Give the server a short chance to remove the installation while the
    // current auth token is still valid. A stalled request must not trap the
    // user inside the authenticated UI.
    if (token != null && token.isNotEmpty) {
      await _bestEffort(
        () => ref.read(pushServiceProvider).unregister(authToken: token),
        timeout: const Duration(seconds: 2),
      );
    }

    try {
      await ref.read(sessionControllerProvider.notifier).logout();
      if (mounted) context.go('/login');
    } catch (error) {
      if (!mounted) return;
      setState(() => _loggingOut = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }

  Future<void> _bestEffort(
    Future<void> Function() action, {
    Duration timeout = const Duration(seconds: 3),
  }) async {
    try {
      await action().timeout(timeout);
    } catch (_) {
      // Logout continues even when a native or network cleanup cannot finish.
    }
  }
}
