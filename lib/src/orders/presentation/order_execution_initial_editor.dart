import 'package:flutter/material.dart';
import 'package:sharix_mobile/generated/l10n/app_localizations.dart';
import 'package:sharix_mobile/src/orders/models/order_execution_models.dart';

class OrderExecutionInitialEditor extends StatelessWidget {
  const OrderExecutionInitialEditor({
    super.key,
    required this.options,
    required this.stages,
    required this.enabled,
    required this.onAddTemplate,
    required this.onAddCustom,
    required this.onRemove,
    required this.onMove,
    required this.onBlockingChanged,
  });

  final OrderExecutionCreationOptions options;
  final List<OrderExecutionInitialStageDraft> stages;
  final bool enabled;
  final ValueChanged<OrderExecutionTemplateOption> onAddTemplate;
  final ValueChanged<OrderExecutionInitialStageDraft> onAddCustom;
  final ValueChanged<int> onRemove;
  final void Function(int from, int to) onMove;
  final void Function(int index, bool value) onBlockingChanged;

  @override
  Widget build(BuildContext context) {
    if (!options.configured) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    final modeLabel = switch (options.mode) {
      'FIXED' => l10n.orderExecutionModeFixed,
      'CATALOG' => l10n.orderExecutionModeCatalog,
      'DYNAMIC' => l10n.orderExecutionModeDynamic,
      _ => options.mode,
    };
    final selected =
        options.canEditInitialStages
            ? stages
            : defaultInitialExecutionStages(options);

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.orderExecutionInitialTitle,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                Chip(label: Text(modeLabel)),
              ],
            ),
            if (options.planTitle.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                options.planTitle,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
            const SizedBox(height: 8),
            Text(
              options.canEditInitialStages
                  ? (options.canReorderInitialStages
                      ? l10n.orderExecutionInitialConfigurableReorderHelp
                      : l10n.orderExecutionInitialConfigurableHelp)
                  : l10n.orderExecutionInitialServerControlledHelp,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            if (!options.available) ...[
              const SizedBox(height: 12),
              Text(
                l10n.orderExecutionUnavailable,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
            if (selected.isNotEmpty) ...[
              const SizedBox(height: 12),
              for (final indexed in selected.indexed)
                _SelectedInitialStage(
                  index: indexed.$1,
                  draft: indexed.$2,
                  options: options,
                  stageCount: selected.length,
                  editable: enabled && options.canEditInitialStages,
                  onRemove: onRemove,
                  onMove: onMove,
                  onBlockingChanged: onBlockingChanged,
                ),
            ] else if (options.available) ...[
              const SizedBox(height: 12),
              Text(
                l10n.orderExecutionInitialEmpty,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ],
            if (enabled && options.canEditInitialStages) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final template in options.stages)
                    if (_canAddTemplate(template))
                      OutlinedButton.icon(
                        onPressed: () => onAddTemplate(template),
                        icon: const Icon(Icons.add),
                        label: Text(template.title),
                      ),
                  if (options.canAddCustomInitialStage &&
                      (options.maxStageCount == null ||
                          stages.length < options.maxStageCount!))
                    OutlinedButton.icon(
                      onPressed: () => _createCustom(context),
                      icon: const Icon(Icons.add_box_outlined),
                      label: Text(l10n.orderExecutionAddCustomStage),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  bool _canAddTemplate(OrderExecutionTemplateOption template) {
    if (!template.canCreate) return false;
    final count =
        stages
            .where(
              (stage) => stage.templatePublicId == template.templatePublicId,
            )
            .length;
    if (!template.allowMultiple && count > 0) return false;
    final max = template.maxOccurrences;
    if (max != null && count >= max) return false;
    final totalMax = options.maxStageCount;
    if (totalMax != null && stages.length >= totalMax) return false;
    return true;
  }

  Future<void> _createCustom(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final title = TextEditingController();
    final description = TextEditingController();
    var blocking = options.defaultDynamicStageBlocksCompletion;
    final result = await showDialog<OrderExecutionInitialStageDraft>(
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
                        if (options.canSetInitialBlocking) ...[
                          const SizedBox(height: 8),
                          SwitchListTile.adaptive(
                            contentPadding: EdgeInsets.zero,
                            title: Text(l10n.orderExecutionBlocksCompletion),
                            value: blocking,
                            onChanged:
                                (value) =>
                                    setDialogState(() => blocking = value),
                          ),
                        ],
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
                        final value = title.text.trim();
                        if (value.isEmpty) return;
                        Navigator.pop(
                          context,
                          OrderExecutionInitialStageDraft(
                            title: value,
                            description: description.text.trim(),
                            blocksOrderCompletion:
                                options.canSetInitialBlocking ? blocking : null,
                          ),
                        );
                      },
                      child: Text(l10n.orderExecutionAdd),
                    ),
                  ],
                ),
          ),
    );
    title.dispose();
    description.dispose();
    if (result != null) onAddCustom(result);
  }
}

class _SelectedInitialStage extends StatelessWidget {
  const _SelectedInitialStage({
    required this.index,
    required this.draft,
    required this.options,
    required this.stageCount,
    required this.editable,
    required this.onRemove,
    required this.onMove,
    required this.onBlockingChanged,
  });

  final int index;
  final OrderExecutionInitialStageDraft draft;
  final OrderExecutionCreationOptions options;
  final int stageCount;
  final bool editable;
  final ValueChanged<int> onRemove;
  final void Function(int from, int to) onMove;
  final void Function(int index, bool value) onBlockingChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final template = options.template(draft.templatePublicId);
    final title = template?.title ?? draft.title;
    final description = template?.description ?? draft.description;
    final defaultBlocking =
        template?.blocksOrderCompletionByDefault ??
        options.defaultDynamicStageBlocksCompletion;
    final blocking = draft.blocksOrderCompletion ?? defaultBlocking;
    final locked =
        template != null &&
        (template.alwaysInclude ||
            (template.createByDefault && !template.canCreate));

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border.all(
            color: Theme.of(context).colorScheme.outlineVariant,
          ),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${index + 1}. $title',
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                  ),
                  if (template?.alwaysInclude == true)
                    Icon(
                      Icons.lock_outline,
                      size: 18,
                      semanticLabel: l10n.orderExecutionRequiredStage,
                    ),
                ],
              ),
              if (description.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(description, style: Theme.of(context).textTheme.bodySmall),
              ],
              if (options.canSetInitialBlocking && editable) ...[
                const SizedBox(height: 4),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  title: Text(l10n.orderExecutionBlocksCompletion),
                  value: blocking,
                  onChanged: (value) => onBlockingChanged(index, value),
                ),
              ] else if (blocking) ...[
                const SizedBox(height: 6),
                Text(
                  l10n.orderExecutionBlocksCompletion,
                  style: Theme.of(context).textTheme.labelMedium,
                ),
              ],
              if (editable) ...[
                const SizedBox(height: 4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    if (options.canReorderInitialStages) ...[
                      IconButton(
                        tooltip: l10n.orderExecutionMoveUp,
                        onPressed:
                            index == 0 ? null : () => onMove(index, index - 1),
                        icon: const Icon(Icons.arrow_upward),
                      ),
                      IconButton(
                        tooltip: l10n.orderExecutionMoveDown,
                        onPressed:
                            index >= stageCount - 1
                                ? null
                                : () => onMove(index, index + 1),
                        icon: const Icon(Icons.arrow_downward),
                      ),
                    ],
                    if (!locked)
                      TextButton.icon(
                        onPressed: () => onRemove(index),
                        icon: const Icon(Icons.delete_outline),
                        label: Text(l10n.orderExecutionRemove),
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
