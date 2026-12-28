import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sharix_mobile/src/auth/data/session_controller.dart';
import 'package:sharix_mobile/src/core/presentation/async_widgets.dart';
import 'package:sharix_mobile/src/core/providers/core_providers.dart';
import 'package:sharix_mobile/src/payments/models/payment_models.dart';
import 'package:sharix_mobile/src/orders/presentation/order_providers.dart';
import 'package:sharix_mobile/src/payments/presentation/payment_providers.dart';
import 'package:sharix_mobile/src/profile/presentation/personal_client_status_card.dart';
import 'package:url_launcher/url_launcher.dart';

class PaymentMethodsScreen extends ConsumerStatefulWidget {
  const PaymentMethodsScreen({super.key});

  @override
  ConsumerState<PaymentMethodsScreen> createState() =>
      _PaymentMethodsScreenState();
}

class _PaymentMethodsScreenState extends ConsumerState<PaymentMethodsScreen>
    with WidgetsBindingObserver {
  bool _busy = false;
  bool _waitingForBinding = false;
  bool _resumeRefreshScheduled = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed ||
        !_waitingForBinding ||
        _resumeRefreshScheduled) {
      return;
    }

    _resumeRefreshScheduled = true;
    if (mounted) {
      setState(() => _waitingForBinding = false);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _resumeRefreshScheduled = false;
      if (mounted) {
        _refreshCards(syncGateway: true);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final configAsync = ref.watch(paymentConfigProvider);
    return configAsync.when(
      loading: () => const LoadingPane(),
      error:
          (error, stack) => ErrorPane(
            error: error,
            onRetry: () => ref.invalidate(paymentConfigProvider),
          ),
      data:
          (config) => RefreshIndicator(
            onRefresh: () => _refreshCards(syncGateway: false),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              children: [
                _PaymentModeCard(config: config),
                if (config.corporateAvailable) ...[
                  const SizedBox(height: 12),
                  _CorporatePaymentsCard(
                    config: config,
                    onOpen: () => _openWeb(config.corporateWebUrl),
                  ),
                ],
                if (!config.personalAvailable && config.personalRole) ...[
                  const SizedBox(height: 12),
                  PersonalClientStatusCard(
                    reason: config.personalReason,
                    canActivateLocally: config.personalCanActivateLocally,
                    accountUrl:
                        config.personalAccountUrl.isEmpty
                            ? config.personalWebUrl
                            : config.personalAccountUrl,
                    busy: _busy,
                    onActivate: _activatePersonalClient,
                    onOpenAccount:
                        () => _openWeb(
                          config.personalAccountUrl.isEmpty
                              ? config.personalWebUrl
                              : config.personalAccountUrl,
                        ),
                  ),
                ],
                if (config.personalAvailable) ...[
                  const SizedBox(height: 20),
                  Text(
                    'Банковские карты',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 8),
                  if (config.cardsEnabled)
                    _cards()
                  else
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Text(
                          config.message.isEmpty
                              ? 'Привязка карт в текущем платежном сценарии недоступна.'
                              : config.message,
                        ),
                      ),
                    ),
                ],
                if (!config.personalAvailable &&
                    !config.personalRole &&
                    !config.corporateAvailable) ...[
                  const SizedBox(height: 16),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(
                        config.personalReason.isEmpty
                            ? 'У пользователя нет роли клиента этого Сервиса.'
                            : config.personalReason,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
    );
  }

  Widget _cards() {
    final cardsAsync = ref.watch(paymentCardsProvider);
    return cardsAsync.when(
      loading:
          () => const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: CircularProgressIndicator()),
          ),
      error:
          (error, stack) => ErrorPane(
            error: error,
            onRetry: () => ref.invalidate(paymentCardsProvider),
          ),
      data:
          (payload) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (payload.message.isNotEmpty && !payload.enabled)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(payload.message),
                  ),
                ),
              if (payload.cards.isEmpty)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Text('Сохраненных карт пока нет.'),
                  ),
                )
              else
                for (final card in payload.cards) _cardTile(card),
              const SizedBox(height: 8),
              FilledButton.icon(
                onPressed: _busy || !payload.enabled ? null : _addCard,
                icon: const Icon(Icons.add_card_outlined),
                label: const Text('Добавить карту'),
              ),
              TextButton.icon(
                onPressed:
                    _busy ? null : () => _refreshCards(syncGateway: true),
                icon: const Icon(Icons.refresh),
                label: const Text('Обновить список карт'),
              ),
              if (_waitingForBinding)
                const Padding(
                  padding: EdgeInsets.only(top: 8),
                  child: Text(
                    'Завершите привязку в браузере и вернитесь в приложение.',
                    textAlign: TextAlign.center,
                  ),
                ),
            ],
          ),
    );
  }

  Widget _cardTile(PaymentCard card) => Card(
    child: ListTile(
      leading: Icon(
        card.ready ? Icons.credit_card : Icons.credit_card_off_outlined,
      ),
      title: Row(
        children: [
          Expanded(child: Text(card.label)),
          if (card.isDefault)
            const Chip(
              label: Text('Основная'),
              visualDensity: VisualDensity.compact,
            ),
        ],
      ),
      subtitle: Text(
        [
          if (card.caption.isNotEmpty && card.caption != card.label)
            card.caption,
          if (card.expiryDate.isNotEmpty) 'до ${card.expiryDate}',
          if (!card.ready) 'Привязка не подтверждена',
        ].join(' · '),
      ),
      trailing: PopupMenuButton<String>(
        enabled: !_busy,
        onSelected: (action) {
          if (action == 'default') _setDefault(card);
          if (action == 'delete') _deleteCard(card);
        },
        itemBuilder:
            (_) => [
              if (!card.isDefault && card.ready)
                const PopupMenuItem(
                  value: 'default',
                  child: Text('Сделать основной'),
                ),
              const PopupMenuItem(value: 'delete', child: Text('Удалить')),
            ],
      ),
    ),
  );

  Future<void> _addCard() async {
    final caption = await _cardCaptionDialog();
    if (caption == null || !mounted) return;
    await _run(() async {
      final result = await ref
          .read(paymentsRepositoryProvider)
          .startCardBinding(caption);
      final uri = Uri.tryParse(result.formUrl);
      if (!result.success || uri == null) {
        throw StateError(
          result.message.isEmpty
              ? 'Платежная форма не была предоставлена.'
              : result.message,
        );
      }
      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!opened) throw StateError('Не удалось открыть платежную форму.');
      if (mounted) setState(() => _waitingForBinding = true);
    });
  }

  Future<String?> _cardCaptionDialog() {
    var value = 'Карта';
    return showDialog<String>(
      context: context,
      builder:
          (dialogContext) => AlertDialog(
            title: const Text('Название карты'),
            content: TextFormField(
              initialValue: value,
              autofocus: true,
              maxLength: 100,
              decoration: const InputDecoration(
                labelText: 'Название',
                hintText: 'Например, Основная карта',
              ),
              onChanged: (text) => value = text,
              onFieldSubmitted: (_) {
                final prepared = value.trim();
                if (prepared.isNotEmpty) Navigator.pop(dialogContext, prepared);
              },
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('Отмена'),
              ),
              FilledButton(
                onPressed: () {
                  final prepared = value.trim();
                  if (prepared.isNotEmpty)
                    Navigator.pop(dialogContext, prepared);
                },
                child: const Text('Продолжить'),
              ),
            ],
          ),
    );
  }

  Future<void> _setDefault(PaymentCard card) => _run(() async {
    final result = await ref
        .read(paymentsRepositoryProvider)
        .setDefaultCard(card.id);
    if (!result.success) throw StateError(result.message);
    invalidatePaymentCards(ref);
  });

  Future<void> _deleteCard(PaymentCard card) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder:
          (dialogContext) => AlertDialog(
            title: const Text('Удалить карту?'),
            content: Text(card.label),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: const Text('Отмена'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(dialogContext, true),
                child: const Text('Удалить'),
              ),
            ],
          ),
    );
    if (confirmed != true || !mounted) return;
    await _run(() async {
      final result = await ref
          .read(paymentsRepositoryProvider)
          .deleteCard(card.id);
      if (!result.success) throw StateError(result.message);
      invalidatePaymentCards(ref);
    });
  }

  Future<void> _refreshCards({required bool syncGateway}) async {
    if (_busy) return;
    await _run(() async {
      if (syncGateway) {
        final result =
            await ref.read(paymentsRepositoryProvider).refreshCards();
        if (!result.success && result.message.isNotEmpty) {
          throw StateError(result.message);
        }
      }
      if (!mounted) return;
      await ref.refresh(paymentCardsProvider.future);
      ref.invalidate(pendingClientPaymentActionOrderProvider);
    });
  }

  Future<void> _activatePersonalClient() async {
    final bootstrap = ref.read(sessionControllerProvider).value?.bootstrap;
    if (bootstrap == null) return;
    await _run(() async {
      await ref
          .read(clientProfileRepositoryProvider)
          .activate(fallback: bootstrap.client);
      await ref.read(sessionControllerProvider.notifier).refresh();
      ref.invalidate(paymentConfigProvider);
      ref.invalidate(paymentCardsProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Личный профиль клиента создан.')),
        );
      }
    });
  }

  Future<void> _openWeb(String rawUrl) async {
    final uri = Uri.tryParse(rawUrl);
    if (uri == null ||
        !await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Не удалось открыть личный кабинет.')),
        );
      }
    }
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.toString())));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }
}

class _PaymentModeCard extends StatelessWidget {
  const _PaymentModeCard({required this.config});

  final PaymentConfig config;

  @override
  Widget build(BuildContext context) => Card(
    child: ListTile(
      leading: const Icon(Icons.account_balance_wallet_outlined),
      title: Text(config.modeLabel),
      subtitle: Text(config.message),
    ),
  );
}

class _CorporatePaymentsCard extends StatelessWidget {
  const _CorporatePaymentsCard({required this.config, required this.onOpen});

  final PaymentConfig config;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Корпоративные платежи',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          Text(config.corporateMessage),
          if (config.corporateClients.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(config.corporateClients.map((item) => item.title).join(', ')),
          ],
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: onOpen,
            icon: const Icon(Icons.open_in_browser),
            label: const Text('Открыть личный кабинет'),
          ),
        ],
      ),
    ),
  );
}
