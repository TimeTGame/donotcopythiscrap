import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:sharix_mobile/src/app/presentation/app_status_banner.dart';
import 'package:sharix_mobile/src/auth/data/session_controller.dart';
import 'package:sharix_mobile/src/core/presentation/async_widgets.dart';
import 'package:sharix_mobile/src/core/providers/core_providers.dart';
import 'package:sharix_mobile/src/core/presentation/terminology.dart';
import 'package:sharix_mobile/src/core/utils/json.dart';
import 'package:sharix_mobile/src/messaging/data/messaging_controller.dart';
import 'package:sharix_mobile/generated/l10n/app_localizations.dart';
import 'package:sharix_mobile/src/messaging/models/order_action_models.dart';
import 'package:sharix_mobile/src/messaging/presentation/order_channels.dart';
import 'package:sharix_mobile/src/location/presentation/order_location_sharing_card.dart';
import 'package:sharix_mobile/src/maps/presentation/order_map_preview.dart';
import 'package:sharix_mobile/src/orders/data/order_action_submission.dart';
import 'package:sharix_mobile/src/orders/models/order_models.dart';
import 'package:sharix_mobile/src/orders/presentation/additional_spending_entry.dart';
import 'package:sharix_mobile/src/orders/presentation/order_action_labels.dart';
import 'package:sharix_mobile/src/orders/presentation/order_action_style.dart';
import 'package:sharix_mobile/src/orders/presentation/order_providers.dart';
import 'package:url_launcher/url_launcher.dart';

class OrderDetailScreen extends ConsumerWidget {
  const OrderDetailScreen({super.key, required this.orderId});
  final int orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(orderDetailProvider(orderId));
    return async.when(
      loading: () => const LoadingPane(),
      error:
          (error, stack) => ErrorPane(
            error: error,
            onRetry: () => ref.invalidate(orderDetailProvider(orderId)),
          ),
      data: (order) => _OrderDetail(order: order),
    );
  }
}

class _OrderDetail extends ConsumerStatefulWidget {
  const _OrderDetail({required this.order});
  final OrderModel order;
  @override
  ConsumerState<_OrderDetail> createState() => _OrderDetailState();
}

class _OrderDetailState extends ConsumerState<_OrderDetail> {
  bool _working = false;
  Future<void> _action(String action, {OrderActionRequest? request}) async {
    if (orderActionRequiresConfirmation(action) &&
        !await _confirmAction(action))
      return;
    if (!mounted) return;
    setState(() => _working = true);
    try {
      final message = await ref
          .read(orderActionSubmissionProvider)
          .submit(widget.order, action, request: request);
      if (mounted) {
        ref.read(appStatusBannerProvider.notifier).show(message);
      }
    } on OrderActionRequestUnavailableException {
      if (mounted) {
        ref
            .read(appStatusBannerProvider.notifier)
            .show(
              AppLocalizations.of(context).orderActionAwaitingHandler,
              isError: true,
            );
      }
    } catch (error) {
      if (mounted) {
        ref
            .read(appStatusBannerProvider.notifier)
            .show(error.toString(), isError: true);
      }
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  Future<bool> _confirmAction(String action) async {
    final normalized = normalizeOrderActionCode(action);
    var label = orderActionLabel(AppLocalizations.of(context), normalized);
    for (final descriptor in widget.order.actions) {
      if (normalizeOrderActionCode(descriptor.code) == normalized &&
          descriptor.title.trim().isNotEmpty) {
        label = descriptor.title.trim();
        break;
      }
    }
    return await showDialog<bool>(
          context: context,
          builder:
              (context) => AlertDialog(
                title: Text(
                  AppLocalizations.of(context).orderActionConfirmTitle,
                ),
                content: Text(
                  AppLocalizations.of(
                    context,
                  ).orderActionConfirmMessage(label, widget.order.id),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context, false),
                    child: Text(
                      AppLocalizations.of(context).orderActionConfirmCancel,
                    ),
                  ),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: Theme.of(context).colorScheme.error,
                      foregroundColor: Theme.of(context).colorScheme.onError,
                    ),
                    onPressed: () => Navigator.pop(context, true),
                    child: Text(label),
                  ),
                ],
              ),
        ) ??
        false;
  }

  Future<void> _pay() async {
    try {
      final uri = await ref
          .read(paymentsRepositoryProvider)
          .authorize(widget.order.id);
      if (uri == null) {
        throw StateError(AppLocalizations.of(context).orderPaymentUrlMissing);
      }
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (error) {
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }

  Future<void> _rate() async {
    final options = widget.order.ratingOptions;
    if (options.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context).ratingOptionsUnavailable),
        ),
      );
      return;
    }

    final event = jsonMap(widget.order.ratingState['event']);
    final currentType = jsonString(event['rating_type']);
    var selectedCode =
        options.any((option) => option.code == currentType)
            ? currentType
            : (options.any((option) => option.code == 'ok')
                ? 'ok'
                : options.first.code);
    final comment = TextEditingController(text: jsonString(event['comment']));
    final accepted = await showDialog<bool>(
      context: context,
      builder:
          (context) => StatefulBuilder(
            builder: (context, setDialogState) {
              final selected = options.firstWhere(
                (option) => option.code == selectedCode,
                orElse: () => options.first,
              );
              return AlertDialog(
                title: Text(AppLocalizations.of(context).ratingDialogTitle),
                content: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          for (final option in options)
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 4,
                                ),
                                child: _RatingOptionButton(
                                  option: option,
                                  selected: option.code == selectedCode,
                                  onPressed:
                                      () => setDialogState(
                                        () => selectedCode = option.code,
                                      ),
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Text(
                        selected.label,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      if (selected.description.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          selected.description,
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ],
                      const SizedBox(height: 16),
                      TextField(
                        controller: comment,
                        maxLines: 3,
                        decoration: InputDecoration(
                          labelText:
                              AppLocalizations.of(context).ratingCommentLabel,
                        ),
                      ),
                    ],
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context, false),
                    child: Text(AppLocalizations.of(context).ratingCancel),
                  ),
                  FilledButton(
                    onPressed: () => Navigator.pop(context, true),
                    child: Text(AppLocalizations.of(context).ratingSubmit),
                  ),
                ],
              );
            },
          ),
    );
    if (accepted == true) {
      await ref
          .read(ordersRepositoryProvider)
          .submitRating(widget.order.id, selectedCode, comment.text.trim());
      ref.invalidate(orderDetailProvider(widget.order.id));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context).ratingSubmitted)),
        );
      }
    }
    comment.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final order = widget.order;
    final profile = ref.watch(buildProfileProvider);
    final session = ref.watch(sessionControllerProvider).value!;
    final manifest = session.manifest!;
    final bootstrap = session.bootstrap!;
    final l10n = AppLocalizations.of(context);
    final executorTerm = mobileTerm(manifest, l10n, 'executor');
    final clientTerm = mobileTerm(manifest, l10n, 'client');
    final currentUserId = bootstrap.user.id;
    final currentUsername = bootstrap.user.username;
    final isClientOwner = order.isClientUser(currentUserId, currentUsername);
    final xmpp = ref.watch(runtimeXmppConfigProvider);
    final liveLocations = ref.watch(
      messagingControllerProvider.select(
        (state) => state.liveLocations[order.id] ?? const {},
      ),
    );
    final executionSnapshot =
        ref.watch(orderExecutionProvider(order.id)).asData?.value;
    final activeRequest = ref.watch(
      messagingControllerProvider.select(
        (state) => state.requestForOrder(
          order.id,
          popupPolicy: 'active_order',
          includeDismissed: true,
        ),
      ),
    );
    bool enabled(String key) => manifest.features[key] == true;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text(
                order.title,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
            ),
            Chip(
              label: Text(
                order.statusName.isEmpty ? order.statusCode : order.statusName,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(l10n.orderDetailOrderService(order.id, order.service.name)),
        const SizedBox(height: 16),
        if (profile.features.maps &&
            enabled('maps') &&
            (order.hasMapPoints || liveLocations.isNotEmpty)) ...[
          OrderMapPreview(
            order: order,
            liveLocations: liveLocations,
            onOpen: () => context.push('/orders/${order.id}/map'),
          ),
          const SizedBox(height: 12),
        ],
        if (order.requiresCardBinding) ...[
          _PaymentCustomerActionCard(
            isClientOwner: isClientOwner,
            onBindCard: isClientOwner ? () => context.push('/payments') : null,
          ),
          const SizedBox(height: 12),
        ],
        if (activeRequest != null) ...[
          _ActiveOrderActionCard(
            request: activeRequest,
            due: _requestIsDue(activeRequest),
            working: _working,
            onAction: (action) => _action(action, request: activeRequest),
          ),
          const SizedBox(height: 12),
        ],
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                _InfoRow(
                  icon: Icons.trip_origin,
                  title: l10n.orderDetailStartLocation,
                  value:
                      order.addressStart.isEmpty
                          ? l10n.orderDetailNotSpecified
                          : order.addressStart,
                ),
                const Divider(),
                _InfoRow(
                  icon: Icons.flag_outlined,
                  title: l10n.orderDetailFinishLocation,
                  value:
                      order.addressFinish.isEmpty
                          ? l10n.orderDetailNotSpecified
                          : order.addressFinish,
                ),
                if (order.asap || order.timeStart != null) ...[
                  const Divider(),
                  _InfoRow(
                    icon: Icons.schedule_outlined,
                    title: l10n.orderDetailTimeStart,
                    value:
                        order.asap
                            ? l10n.orderScheduleNow
                            : _dateTimeLabel(order.timeStart!),
                  ),
                ],
                if (order.timeFinishReal != null) ...[
                  const Divider(),
                  _InfoRow(
                    icon: Icons.task_alt_outlined,
                    title: AppLocalizations.of(context).orderActualFinish,
                    value: _dateTimeLabel(order.timeFinishReal!),
                  ),
                ] else ...[
                  if (order.timeFinishPlaced != null) ...[
                    const Divider(),
                    _InfoRow(
                      icon: Icons.event_available_outlined,
                      title: l10n.orderDetailRequestedFinish,
                      value: _dateTimeLabel(order.timeFinishPlaced!),
                    ),
                  ],
                  if (order.timeFinishPredicted != null &&
                      !_sameMoment(
                        order.timeFinishPredicted,
                        order.timeFinishPlaced,
                      )) ...[
                    const Divider(),
                    _InfoRow(
                      icon: Icons.update_outlined,
                      title: l10n.orderDetailPredictedFinish,
                      value: _dateTimeLabel(order.timeFinishPredicted!),
                    ),
                  ],
                ],
                if (order.hasRequestedDuration) ...[
                  const Divider(),
                  _InfoRow(
                    icon: Icons.timer_outlined,
                    title: l10n.orderRequestedDurationDetail,
                    value:
                        '${order.requestedDurationValue} '
                        '${_durationUnitLabel(l10n, order.requestedDurationUnit)}',
                  ),
                ],
                if (order.provider != null) ...[
                  const Divider(),
                  _InfoRow(
                    icon: Icons.badge_outlined,
                    title: executorTerm,
                    value: order.provider!.displayName,
                  ),
                ],
                if (order.client != null) ...[
                  const Divider(),
                  _InfoRow(
                    icon: Icons.person_outline,
                    title: clientTerm,
                    value: order.client!.displayName,
                  ),
                ],
                if (order.corporateClientTitle?.isNotEmpty == true) ...[
                  const Divider(),
                  _InfoRow(
                    icon: Icons.business_outlined,
                    title: l10n.orderDetailOrganization,
                    value: order.corporateClientTitle!,
                  ),
                ],
                if (order.service.usesQuantity) ...[
                  const Divider(),
                  _InfoRow(
                    icon: Icons.numbers_outlined,
                    title: l10n.orderQuantityLabel,
                    value: order.quantity,
                  ),
                ],
                if (order.price != null) ...[
                  const Divider(),
                  _InfoRow(
                    icon: Icons.payments_outlined,
                    title: l10n.orderDetailPrice,
                    value: l10n.orderDetailPriceValue(order.price!),
                  ),
                ],
              ],
            ),
          ),
        ),
        if (order.providerRequirementsInherited.isNotEmpty ||
            order.providerRequirementsDelta.isNotEmpty ||
            order.providerRequirementsEffective.isNotEmpty) ...[
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.orderProviderRequirementsTitle,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    l10n.orderProviderRequirementsEffectiveHelp,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  if (order.providerRequirementsInherited.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Text(
                      l10n.orderProviderRequirementsInherited,
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    for (final requirement
                        in order.providerRequirementsInherited)
                      _ProviderRequirementTile(requirement: requirement),
                  ],
                  if (order.providerRequirementsDelta.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Text(
                      l10n.orderProviderRequirementsDelta,
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    for (final requirement in order.providerRequirementsDelta)
                      _ProviderRequirementTile(requirement: requirement),
                  ],
                  if (order.providerRequirementsEffective.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Text(
                      l10n.orderProviderRequirementsEffective,
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    for (final requirement
                        in order.providerRequirementsEffective)
                      _ProviderRequirementTile(requirement: requirement),
                  ],
                ],
              ),
            ),
          ),
        ],
        if (enabled('order_location') &&
            order.isLocationSharingActive &&
            order.provider != null) ...[
          const SizedBox(height: 12),
          OrderLocationSharingCard(order: order),
          const SizedBox(height: 12),
        ],
        if (xmpp.enabled && enabled('xmpp') && order.isProviderActive) ...[
          OrderChannelsCard(orderId: order.id),
          const SizedBox(height: 12),
        ],
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            if (profile.features.maps && enabled('maps'))
              OutlinedButton.icon(
                onPressed: () => context.push('/orders/${order.id}/map'),
                icon: const Icon(Icons.map_outlined),
                label: Text(l10n.orderDetailMap),
              ),
            if (xmpp.enabled && enabled('xmpp'))
              OutlinedButton.icon(
                onPressed: () => context.push('/orders/${order.id}/rooms'),
                icon: const Icon(Icons.chat_bubble_outline),
                label: Text(l10n.orderDetailChats),
              ),
            if (profile.features.payments &&
                enabled('payments') &&
                order.canPay)
              OutlinedButton.icon(
                onPressed: _pay,
                icon: const Icon(Icons.credit_card),
                label: Text(l10n.orderDetailPay),
              ),
            if (profile.features.rating && enabled('rating') && order.canRate)
              OutlinedButton.icon(
                onPressed: _rate,
                icon: const Icon(Icons.star_outline),
                label: Text(l10n.orderDetailRate),
              ),
            AdditionalSpendingEntry(orderId: order.id),
            if (executionSnapshot?.configured == true)
              OutlinedButton.icon(
                onPressed: () => context.push('/orders/${order.id}/execution'),
                icon: const Icon(Icons.account_tree_outlined),
                label: Text(AppLocalizations.of(context).orderExecutionOpen),
              ),
            if (enabled('order_events'))
              OutlinedButton.icon(
                onPressed: () => context.push('/orders/${order.id}/events'),
                icon: const Icon(Icons.timeline_outlined),
                label: Text(l10n.orderDetailProgress),
              ),
            if (enabled('legal_documents'))
              OutlinedButton.icon(
                onPressed: () => context.push('/orders/${order.id}/documents'),
                icon: const Icon(Icons.description_outlined),
                label: Text(l10n.orderDetailTerms),
              ),
          ],
        ),
        if (order.actions.isNotEmpty) ...[
          const SizedBox(height: 20),
          Text(
            AppLocalizations.of(context).orderActionsTitle,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 10),
          for (final action in order.actions.where(
            (item) => isPrimaryOrderProgressAction(item.code),
          ))
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(54),
                    textStyle: Theme.of(context).textTheme.titleMedium,
                  ),
                  onPressed: _working ? null : () => _action(action.code),
                  icon: Icon(orderActionIcon(action.code)),
                  label: Text(action.title),
                ),
              ),
            ),
          for (final action in order.actions.where(
            (item) =>
                !isPrimaryOrderProgressAction(item.code) &&
                !orderActionRequiresConfirmation(item.code),
          ))
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.tonalIcon(
                  onPressed: _working ? null : () => _action(action.code),
                  icon: Icon(orderActionIcon(action.code)),
                  label: Text(action.title),
                ),
              ),
            ),
          if (order.actions.any(
            (item) => orderActionRequiresConfirmation(item.code),
          )) ...[
            const Divider(height: 28),
            for (final action in order.actions.where(
              (item) => orderActionRequiresConfirmation(item.code),
            ))
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(50),
                      foregroundColor: Theme.of(context).colorScheme.error,
                      side: BorderSide(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                    onPressed: _working ? null : () => _action(action.code),
                    icon: Icon(orderActionIcon(action.code)),
                    label: Text(action.title),
                  ),
                ),
              ),
          ],
        ],
      ],
    );
  }
}

String _dateTimeLabel(DateTime value) =>
    DateFormat('dd.MM.yyyy HH:mm').format(value.toLocal());

String _durationUnitLabel(AppLocalizations l10n, String unit) {
  switch (unit) {
    case 'minutes':
      return l10n.durationUnitMinutes;
    case 'hours':
      return l10n.durationUnitHours;
    case 'days':
      return l10n.durationUnitDays;
    case 'weeks':
      return l10n.durationUnitWeeks;
    case 'months':
      return l10n.durationUnitMonths;
    case 'years':
      return l10n.durationUnitYears;
    default:
      return unit;
  }
}

bool _sameMoment(DateTime? left, DateTime? right) {
  if (left == null || right == null) return left == right;
  return left.toUtc().millisecondsSinceEpoch ==
      right.toUtc().millisecondsSinceEpoch;
}

bool _requestIsDue(OrderActionRequest request) =>
    request.dueAt != null && !DateTime.now().isBefore(request.dueAt!);

class _PaymentCustomerActionCard extends StatelessWidget {
  const _PaymentCustomerActionCard({
    required this.isClientOwner,
    required this.onBindCard,
  });

  final bool isClientOwner;
  final VoidCallback? onBindCard;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Card(
      color: Theme.of(context).colorScheme.tertiaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.credit_card_off_outlined,
                  color: Theme.of(context).colorScheme.onTertiaryContainer,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.orderPaymentActionRequiredTitle,
                        style: Theme.of(
                          context,
                        ).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          color:
                              Theme.of(context).colorScheme.onTertiaryContainer,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        isClientOwner
                            ? l10n.orderBindCardRequiredMessage
                            : l10n.orderWaitingClientActionMessage,
                        style: TextStyle(
                          color:
                              Theme.of(context).colorScheme.onTertiaryContainer,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (isClientOwner && onBindCard != null) ...[
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: onBindCard,
                icon: const Icon(Icons.credit_card),
                label: Text(l10n.orderBindCardButton),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ActiveOrderActionCard extends StatelessWidget {
  const _ActiveOrderActionCard({
    required this.request,
    required this.due,
    required this.working,
    required this.onAction,
  });

  final OrderActionRequest request;
  final bool due;
  final bool working;
  final ValueChanged<String> onAction;

  @override
  Widget build(BuildContext context) {
    return Card(
      color:
          due
              ? Theme.of(context).colorScheme.errorContainer
              : Theme.of(context).colorScheme.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.notification_important_outlined),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    request.title.isEmpty
                        ? AppLocalizations.of(context).orderDetailActionRequired
                        : request.title,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
              ],
            ),
            if (request.message.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(request.message),
            ],
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (request.alternativeAction.isNotEmpty)
                  OutlinedButton(
                    onPressed:
                        working
                            ? null
                            : () => onAction(request.alternativeAction),
                    child: Text(
                      orderActionLabel(
                        AppLocalizations.of(context),
                        request.alternativeAction,
                      ),
                    ),
                  ),
                FilledButton(
                  onPressed:
                      working ? null : () => onAction(request.requiredAction),
                  child: Text(
                    orderActionLabel(
                      AppLocalizations.of(context),
                      request.requiredAction,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _RatingOptionButton extends StatelessWidget {
  const _RatingOptionButton({
    required this.option,
    required this.selected,
    required this.onPressed,
  });

  final OrderRatingOption option;
  final bool selected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final (icon, color) = switch (option.code) {
      'neg' => (Icons.thumb_down_alt, Colors.red),
      'ok' => (Icons.thumb_up_alt, Colors.green),
      'pos' => (Icons.favorite, Theme.of(context).colorScheme.primary),
      _ => (Icons.help_outline, Theme.of(context).colorScheme.onSurfaceVariant),
    };
    return Tooltip(
      message: option.label,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
          side: BorderSide(
            color: selected ? color : Theme.of(context).dividerColor,
            width: selected ? 2 : 1,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 30),
            if (option.shortLabel.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                option.shortLabel,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ProviderRequirementTile extends StatelessWidget {
  const _ProviderRequirementTile({required this.requirement});

  final ProviderRequirementItem requirement;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final status =
        requirement.satisfied == true
            ? l10n.orderProviderRequirementSatisfied
            : requirement.satisfied == false
            ? l10n.orderProviderRequirementRequired
            : l10n.orderProviderRequirementNotEvaluated;
    final icon =
        requirement.satisfied == true
            ? Icons.verified_outlined
            : requirement.satisfied == false
            ? Icons.pending_actions_outlined
            : Icons.help_outline;

    return ListTile(
      contentPadding: EdgeInsets.zero,
      dense: true,
      leading: Icon(icon),
      title: Text(requirement.title),
      subtitle: Text(
        [
          if (requirement.level.isNotEmpty) requirement.level,
          if (requirement.isOrderDelta) l10n.orderProviderRequirementOrderDelta,
        ].join(' · '),
      ),
      trailing: Text(status),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.title,
    required this.value,
  });
  final IconData icon;
  final String title;
  final String value;
  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Icon(icon, size: 20),
      const SizedBox(width: 12),
      SizedBox(
        width: 100,
        child: Text(title, style: Theme.of(context).textTheme.bodySmall),
      ),
      Expanded(child: Text(value)),
    ],
  );
}
