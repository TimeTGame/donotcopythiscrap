import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:sharix_mobile/generated/l10n/app_localizations.dart';
import 'package:sharix_mobile/src/core/providers/core_providers.dart';
import 'package:sharix_mobile/src/orders/models/additional_spending_models.dart';
import 'package:sharix_mobile/src/orders/models/order_execution_models.dart';
import 'package:sharix_mobile/src/orders/presentation/order_providers.dart';

class OrderExecutionScreen extends ConsumerStatefulWidget {
  const OrderExecutionScreen({super.key, required this.orderId});

  final int orderId;

  @override
  ConsumerState<OrderExecutionScreen> createState() =>
      _OrderExecutionScreenState();
}

class _OrderExecutionScreenState extends ConsumerState<OrderExecutionScreen> {
  bool _working = false;

  Future<void> _refresh() async {
    ref.invalidate(orderExecutionProvider(widget.orderId));
    await ref.read(orderExecutionProvider(widget.orderId).future);
  }

  Future<void> _mutate(
    String actionCode, {
    Map<String, dynamic> payload = const {},
  }) async {
    if (_working) return;
    setState(() => _working = true);
    try {
      await ref
          .read(ordersRepositoryProvider)
          .performExecutionAction(widget.orderId, actionCode, payload: payload);
      ref.invalidate(orderExecutionProvider(widget.orderId));
      ref.invalidate(orderDetailProvider(widget.orderId));
      await ref.read(orderExecutionProvider(widget.orderId).future);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.toString())));
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  Future<void> _addCustomStage(OrderExecutionSnapshot snapshot) async {
    final l10n = AppLocalizations.of(context);
    final title = TextEditingController();
    final description = TextEditingController();
    var blocking = false;
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder:
          (context) => StatefulBuilder(
            builder:
                (context, setDialogState) => AlertDialog(
                  title: Text(l10n.orderExecutionCustomDialogTitle),
                  content: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        TextField(
                          controller: title,
                          autofocus: true,
                          decoration: InputDecoration(
                            labelText: l10n.orderExecutionCustomTitle,
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: description,
                          maxLines: 3,
                          decoration: InputDecoration(
                            labelText: l10n.orderExecutionCustomDescription,
                          ),
                        ),
                        if (snapshot.policy.capabilities.canSetBlocking)
                          SwitchListTile.adaptive(
                            contentPadding: EdgeInsets.zero,
                            title: Text(l10n.orderExecutionBlocksCompletion),
                            value: blocking,
                            onChanged:
                                (value) =>
                                    setDialogState(() => blocking = value),
                          ),
                      ],
                    ),
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: Text(l10n.orderExecutionCancel),
                    ),
                    FilledButton(
                      onPressed: () {
                        if (title.text.trim().isEmpty) return;
                        Navigator.pop(context, {
                          'title': title.text.trim(),
                          if (description.text.trim().isNotEmpty)
                            'description': description.text.trim(),
                          if (snapshot.policy.capabilities.canSetBlocking)
                            'blocks_order_completion': blocking,
                        });
                      },
                      child: Text(l10n.orderExecutionAdd),
                    ),
                  ],
                ),
          ),
    );
    title.dispose();
    description.dispose();
    if (result != null) {
      await _mutate('create_stage', payload: result);
    }
  }

  Future<void> _comment(OrderExecutionStage stage) async {
    final l10n = AppLocalizations.of(context);
    final controller = TextEditingController();
    final body = await showDialog<String>(
      context: context,
      builder:
          (context) => AlertDialog(
            title: Text(l10n.orderExecutionComment),
            content: TextField(
              controller: controller,
              autofocus: true,
              maxLines: 4,
              decoration: InputDecoration(
                hintText: l10n.orderExecutionCommentHint,
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(l10n.orderExecutionCancel),
              ),
              FilledButton(
                onPressed: () {
                  final value = controller.text.trim();
                  if (value.isNotEmpty) Navigator.pop(context, value);
                },
                child: Text(l10n.orderExecutionAddComment),
              ),
            ],
          ),
    );
    controller.dispose();
    if (body != null) {
      await _mutate(
        'comment',
        payload: {'stage_public_id': stage.publicId, 'body': body},
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final asyncSnapshot = ref.watch(orderExecutionProvider(widget.orderId));
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.orderExecutionTitle),
        actions: [
          IconButton(
            tooltip: l10n.orderExecutionRefresh,
            onPressed: _working ? null : _refresh,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: asyncSnapshot.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error:
            (error, _) => _ExecutionMessage(
              icon: Icons.error_outline,
              message: error.toString(),
              actionLabel: l10n.orderExecutionRefresh,
              onAction: _refresh,
            ),
        data: (snapshot) => _buildSnapshot(context, snapshot),
      ),
    );
  }

  Widget _buildSnapshot(BuildContext context, OrderExecutionSnapshot snapshot) {
    final l10n = AppLocalizations.of(context);
    if (!snapshot.configured) {
      return _ExecutionMessage(
        icon: Icons.account_tree_outlined,
        message: l10n.orderExecutionNotConfigured,
      );
    }
    if (!snapshot.available) {
      return _ExecutionMessage(
        icon: Icons.warning_amber_outlined,
        message: l10n.orderExecutionUnavailable,
      );
    }
    if (!snapshot.initialized) {
      return _ExecutionMessage(
        icon: Icons.hourglass_empty,
        message: l10n.orderExecutionNotInitialized,
        actionLabel: l10n.orderExecutionRefresh,
        onAction: _refresh,
      );
    }

    return RefreshIndicator(
      onRefresh: _refresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          _ExecutionSummary(snapshot: snapshot),
          const SizedBox(height: 12),
          _AddStagePanel(
            snapshot: snapshot,
            enabled: !_working,
            onTemplate:
                (template) => _mutate(
                  'create_stage',
                  payload: {'template_public_id': template.templatePublicId},
                ),
            onCustom: () => _addCustomStage(snapshot),
          ),
          if (snapshot.stages.isEmpty) ...[
            const SizedBox(height: 16),
            Text(l10n.orderExecutionNoStages),
          ] else ...[
            for (final stage in snapshot.stages) ...[
              const SizedBox(height: 12),
              OrderExecutionStageCard(
                stage: stage,
                enabled: !_working,
                onAction:
                    (action, payload) => _mutate(action, payload: payload),
                onComment: () => _comment(stage),
                onAdditionalExpense:
                    stage.can(AdditionalSpendingAction.createPurchase)
                        ? () => context.push(
                          '/orders/${widget.orderId}/additional-spending'
                          '?stage=${Uri.encodeQueryComponent(stage.publicId)}',
                        )
                        : null,
              ),
            ],
          ],
          if (snapshot.related.artifacts.isNotEmpty) ...[
            const SizedBox(height: 24),
            Text(
              l10n.orderExecutionArtifacts,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            for (final artifact in snapshot.related.artifacts)
              ListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                leading: const Icon(Icons.attach_file),
                title: Text(artifact.title),
                subtitle: Text(
                  [
                    artifact.typeCode,
                    if (artifact.filename.isNotEmpty) artifact.filename,
                  ].where((value) => value.isNotEmpty).join(' · '),
                ),
              ),
          ],
          if (snapshot.related.correspondence.isNotEmpty) ...[
            const SizedBox(height: 24),
            Text(
              l10n.orderExecutionCorrespondence,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            for (final item in snapshot.related.correspondence)
              ListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                leading: const Icon(Icons.mail_outline),
                title: Text(
                  item.subject.isEmpty ? item.channelCode : item.subject,
                ),
                subtitle: Text(
                  [
                    if (item.body.isNotEmpty) item.body,
                    if ((item.receivedAt ?? item.sentAt) != null)
                      DateFormat(
                        'dd.MM.yyyy HH:mm',
                      ).format((item.receivedAt ?? item.sentAt)!.toLocal()),
                  ].join('\n'),
                  maxLines: 4,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
          ],
          if (snapshot.related.additionalCosts.isNotEmpty) ...[
            const SizedBox(height: 24),
            Text(
              l10n.orderExecutionAdditionalCosts,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            for (final item in snapshot.related.additionalCosts)
              ListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                leading: const Icon(Icons.receipt_long_outlined),
                title: Text('${item.amount} ${item.currency}'),
                subtitle: Text(
                  [
                    item.kind,
                    item.compensationStatus,
                    if (item.compensationReference.isNotEmpty)
                      item.compensationReference,
                  ].where((value) => value.isNotEmpty).join(' · '),
                ),
              ),
          ],
          if (snapshot.timeline.isNotEmpty) ...[
            const SizedBox(height: 24),
            Text(
              l10n.orderExecutionTimeline,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            for (final entry in snapshot.timeline.take(30))
              ListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                leading: const Icon(Icons.history),
                title: Text(entry.title.isEmpty ? entry.kind : entry.title),
                subtitle: Text(
                  [
                    if (entry.body.isNotEmpty) entry.body,
                    if (entry.occurredAt != null)
                      DateFormat(
                        'dd.MM.yyyy HH:mm',
                      ).format(entry.occurredAt!.toLocal()),
                  ].join('\n'),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _ExecutionSummary extends StatelessWidget {
  const _ExecutionSummary({required this.snapshot});

  final OrderExecutionSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final title = snapshot.policy.planTitle.trim();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title.isEmpty ? l10n.orderExecutionTitle : title,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 4),
            Text(_modeLabel(l10n, snapshot.mode)),
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  snapshot.completionGate.allowed
                      ? Icons.check_circle_outline
                      : Icons.lock_outline,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    snapshot.completionGate.allowed
                        ? l10n.orderExecutionCompletionAllowed
                        : (snapshot.completionGate.reason.isNotEmpty
                            ? snapshot.completionGate.reason
                            : l10n.orderExecutionCompletionBlocked),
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

class _AddStagePanel extends StatelessWidget {
  const _AddStagePanel({
    required this.snapshot,
    required this.enabled,
    required this.onTemplate,
    required this.onCustom,
  });

  final OrderExecutionSnapshot snapshot;
  final bool enabled;
  final ValueChanged<OrderExecutionTemplateOption> onTemplate;
  final VoidCallback onCustom;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final templates =
        snapshot.policy.capabilities.canAddStage
            ? snapshot.policy.stages
                .where((template) => template.canCreate)
                .toList(growable: false)
            : const <OrderExecutionTemplateOption>[];
    final showCustom = snapshot.policy.capabilities.canAddCustomStage;
    if (templates.isEmpty && !showCustom) return const SizedBox.shrink();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.orderExecutionAddStage,
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final template in templates)
                  OutlinedButton.icon(
                    onPressed: enabled ? () => onTemplate(template) : null,
                    icon: const Icon(Icons.add),
                    label: Text(template.title),
                  ),
                if (showCustom)
                  OutlinedButton.icon(
                    onPressed: enabled ? onCustom : null,
                    icon: const Icon(Icons.add_box_outlined),
                    label: Text(l10n.orderExecutionAddCustomStage),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class OrderExecutionStageCard extends StatelessWidget {
  const OrderExecutionStageCard({
    super.key,
    required this.stage,
    required this.enabled,
    required this.onAction,
    required this.onComment,
    this.onAdditionalExpense,
  });

  final OrderExecutionStage stage;
  final bool enabled;
  final void Function(String action, Map<String, dynamic> payload) onAction;
  final VoidCallback onComment;
  final VoidCallback? onAdditionalExpense;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    stage.title,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                Chip(
                  label: Text(
                    stage.completed
                        ? l10n.orderExecutionStatusCompleted
                        : l10n.orderExecutionStatusPending,
                  ),
                ),
              ],
            ),
            if (stage.description.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(stage.description),
            ],
            if (stage.blocksOrderCompletion) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(Icons.lock_outline, size: 18),
                  const SizedBox(width: 6),
                  Expanded(child: Text(l10n.orderExecutionBlocksCompletion)),
                ],
              ),
            ],
            if (stage.places.isNotEmpty) ...[
              const SizedBox(height: 12),
              for (final place in stage.places)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  leading: const Icon(Icons.place_outlined),
                  title: Text(
                    place.label.isEmpty
                        ? l10n.orderExecutionPlace
                        : place.label,
                  ),
                  subtitle: Text(
                    [
                      place.address,
                      place.instructions,
                    ].where((value) => value.isNotEmpty).join('\n'),
                  ),
                ),
            ],
            if (stage.checklist.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                l10n.orderExecutionChecklist,
                style: Theme.of(context).textTheme.titleSmall,
              ),
              for (final item in stage.checklist)
                _ChecklistRow(
                  stage: stage,
                  item: item,
                  enabled: enabled,
                  onAction: onAction,
                ),
            ],
            if (stage.comments.isNotEmpty) ...[
              const SizedBox(height: 12),
              for (final comment in stage.comments.take(10))
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  leading: const Icon(Icons.comment_outlined),
                  title: Text(comment.body),
                  subtitle:
                      comment.createdAt == null
                          ? null
                          : Text(
                            DateFormat(
                              'dd.MM.yyyy HH:mm',
                            ).format(comment.createdAt!.toLocal()),
                          ),
                ),
            ],
            if (_hasStageControls(stage)) ...[
              const Divider(height: 24),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (stage.can('complete'))
                    FilledButton.icon(
                      key: ValueKey('stage-${stage.publicId}-complete'),
                      onPressed:
                          enabled
                              ? () => onAction(
                                'complete_stage',
                                _stagePayload(stage),
                              )
                              : null,
                      icon: const Icon(Icons.check),
                      label: Text(l10n.orderExecutionComplete),
                    ),
                  if (stage.can('reopen'))
                    OutlinedButton.icon(
                      key: ValueKey('stage-${stage.publicId}-reopen'),
                      onPressed:
                          enabled
                              ? () =>
                                  onAction('reopen_stage', _stagePayload(stage))
                              : null,
                      icon: const Icon(Icons.restart_alt),
                      label: Text(l10n.orderExecutionReopen),
                    ),
                  if (stage.can('set_blocking'))
                    OutlinedButton.icon(
                      key: ValueKey('stage-${stage.publicId}-blocking'),
                      onPressed:
                          enabled
                              ? () => onAction('set_blocking', {
                                ..._stagePayload(stage),
                                'blocks_order_completion':
                                    !stage.blocksOrderCompletion,
                              })
                              : null,
                      icon: Icon(
                        stage.blocksOrderCompletion
                            ? Icons.lock_open_outlined
                            : Icons.lock_outline,
                      ),
                      label: Text(l10n.orderExecutionSetBlocking),
                    ),
                  if (stage.can('move_up'))
                    IconButton.outlined(
                      key: ValueKey('stage-${stage.publicId}-up'),
                      tooltip: l10n.orderExecutionMoveUp,
                      onPressed:
                          enabled
                              ? () => onAction('move_up', _stagePayload(stage))
                              : null,
                      icon: const Icon(Icons.arrow_upward),
                    ),
                  if (stage.can('move_down'))
                    IconButton.outlined(
                      key: ValueKey('stage-${stage.publicId}-down'),
                      tooltip: l10n.orderExecutionMoveDown,
                      onPressed:
                          enabled
                              ? () =>
                                  onAction('move_down', _stagePayload(stage))
                              : null,
                      icon: const Icon(Icons.arrow_downward),
                    ),
                  if (stage.can(AdditionalSpendingAction.createPurchase) &&
                      onAdditionalExpense != null)
                    OutlinedButton.icon(
                      key: ValueKey('stage-${stage.publicId}-expense'),
                      onPressed: enabled ? onAdditionalExpense : null,
                      icon: const Icon(Icons.receipt_long_outlined),
                      label: Text(l10n.additionalSpendingStageExpense),
                    ),
                  if (stage.can('comment'))
                    OutlinedButton.icon(
                      key: ValueKey('stage-${stage.publicId}-comment'),
                      onPressed: enabled ? onComment : null,
                      icon: const Icon(Icons.comment_outlined),
                      label: Text(l10n.orderExecutionComment),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ChecklistRow extends StatelessWidget {
  const _ChecklistRow({
    required this.stage,
    required this.item,
    required this.enabled,
    required this.onAction,
  });

  final OrderExecutionStage stage;
  final OrderExecutionChecklistItem item;
  final bool enabled;
  final void Function(String action, Map<String, dynamic> payload) onAction;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final complete = item.status == 'COMPLETED';
    final skipped = item.status == 'SKIPPED';
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                complete
                    ? Icons.check_circle
                    : skipped
                    ? Icons.remove_circle_outline
                    : Icons.radio_button_unchecked,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(item.title),
                    if (item.description.isNotEmpty)
                      Text(
                        item.description,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                  ],
                ),
              ),
            ],
          ),
          if (item.availableActions.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(left: 28, top: 4),
              child: Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  if (item.can('complete_checklist'))
                    TextButton(
                      key: ValueKey('checklist-${item.publicId}-complete'),
                      onPressed:
                          enabled
                              ? () => onAction(
                                'complete_checklist',
                                _checklistPayload(stage, item),
                              )
                              : null,
                      child: Text(l10n.orderExecutionChecklistComplete),
                    ),
                  if (item.can('reopen_checklist'))
                    TextButton(
                      key: ValueKey('checklist-${item.publicId}-reopen'),
                      onPressed:
                          enabled
                              ? () => onAction(
                                'reopen_checklist',
                                _checklistPayload(stage, item),
                              )
                              : null,
                      child: Text(l10n.orderExecutionChecklistReopen),
                    ),
                  if (item.can('skip_checklist'))
                    TextButton(
                      key: ValueKey('checklist-${item.publicId}-skip'),
                      onPressed:
                          enabled
                              ? () => onAction(
                                'skip_checklist',
                                _checklistPayload(stage, item),
                              )
                              : null,
                      child: Text(l10n.orderExecutionChecklistSkip),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _ExecutionMessage extends StatelessWidget {
  const _ExecutionMessage({
    required this.icon,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String message;
  final String? actionLabel;
  final Future<void> Function()? onAction;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 40),
          const SizedBox(height: 12),
          Text(message, textAlign: TextAlign.center),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: () => onAction!(),
              child: Text(actionLabel!),
            ),
          ],
        ],
      ),
    ),
  );
}

bool _hasStageControls(OrderExecutionStage stage) => const {
  'complete',
  'reopen',
  'set_blocking',
  'move_up',
  'move_down',
  'comment',
  AdditionalSpendingAction.createPurchase,
}.any(stage.can);

Map<String, dynamic> _stagePayload(OrderExecutionStage stage) => {
  'stage_public_id': stage.publicId,
};

Map<String, dynamic> _checklistPayload(
  OrderExecutionStage stage,
  OrderExecutionChecklistItem item,
) => {'stage_public_id': stage.publicId, 'checklist_public_id': item.publicId};

String _modeLabel(AppLocalizations l10n, String mode) => switch (mode) {
  'FIXED' => l10n.orderExecutionModeFixed,
  'CATALOG' => l10n.orderExecutionModeCatalog,
  'DYNAMIC' => l10n.orderExecutionModeDynamic,
  _ => mode,
};
