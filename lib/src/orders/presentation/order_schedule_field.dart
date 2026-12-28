import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:sharix_mobile/generated/l10n/app_localizations.dart';

enum OrderScheduleMode { now, scheduled }

class OrderScheduleField extends StatelessWidget {
  const OrderScheduleField({
    super.key,
    required this.mode,
    required this.start,
    required this.includeFinish,
    required this.finish,
    required this.onModeChanged,
    required this.onStartChanged,
    required this.onIncludeFinishChanged,
    required this.onFinishChanged,
    this.errorText,
    this.modeLocked = false,
    this.startLocked = false,
    this.finishLocked = false,
    this.allowFinish = true,
  });

  final OrderScheduleMode mode;
  final DateTime? start;
  final bool includeFinish;
  final DateTime? finish;
  final ValueChanged<OrderScheduleMode> onModeChanged;
  final ValueChanged<DateTime> onStartChanged;
  final ValueChanged<bool> onIncludeFinishChanged;
  final ValueChanged<DateTime> onFinishChanged;
  final String? errorText;
  final bool modeLocked;
  final bool startLocked;
  final bool finishLocked;
  final bool allowFinish;

  @override
  Widget build(BuildContext context) {
    final scheduled = mode == OrderScheduleMode.scheduled;
    final l10n = AppLocalizations.of(context);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.orderScheduleTitle,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            SegmentedButton<OrderScheduleMode>(
              segments: [
                ButtonSegment(
                  value: OrderScheduleMode.now,
                  icon: Icon(Icons.bolt_outlined),
                  label: Text(l10n.orderScheduleNow),
                ),
                ButtonSegment(
                  value: OrderScheduleMode.scheduled,
                  icon: Icon(Icons.schedule_outlined),
                  label: Text(l10n.orderScheduleScheduled),
                ),
              ],
              selected: {mode},
              onSelectionChanged:
                  modeLocked
                      ? null
                      : (selection) {
                        onModeChanged(selection.first);
                      },
            ),
            if (scheduled) ...[
              const SizedBox(height: 16),
              _DateTimeTile(
                label: l10n.orderScheduleStart,
                value: start,
                icon: Icons.event_available_outlined,
                onChanged: onStartChanged,
                locked: startLocked,
              ),
              if (allowFinish) ...[
                const SizedBox(height: 4),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  title: Text(l10n.orderScheduleIncludeFinish),
                  subtitle: Text(l10n.orderScheduleFinishHelp),
                  value: includeFinish,
                  onChanged: finishLocked ? null : onIncludeFinishChanged,
                ),
                if (includeFinish)
                  _DateTimeTile(
                    label: l10n.orderScheduleFinish,
                    value: finish,
                    icon: Icons.event_busy_outlined,
                    onChanged: onFinishChanged,
                    locked: finishLocked,
                  ),
              ],
            ],
            if (modeLocked || startLocked || (allowFinish && finishLocked)) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(Icons.lock_outline, size: 18),
                  const SizedBox(width: 8),
                  Expanded(child: Text(l10n.orderScheduleLocked)),
                ],
              ),
            ],
            if (errorText != null && errorText!.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                errorText!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _DateTimeTile extends StatelessWidget {
  const _DateTimeTile({
    required this.label,
    required this.value,
    required this.icon,
    required this.onChanged,
    this.locked = false,
  });

  final String label;
  final DateTime? value;
  final IconData icon;
  final ValueChanged<DateTime> onChanged;
  final bool locked;

  @override
  Widget build(BuildContext context) {
    final formatted =
        value == null
            ? AppLocalizations.of(context).orderSchedulePickDateTime
            : DateFormat('dd.MM.yyyy, HH:mm').format(value!.toLocal());
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap:
          locked
              ? null
              : () async {
                final selected = await _pickDateTime(context, value);
                if (selected != null) onChanged(selected);
              },
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon),
          suffixIcon: Icon(
            locked ? Icons.lock_outline : Icons.edit_calendar_outlined,
          ),
        ),
        child: Text(formatted),
      ),
    );
  }
}

Future<DateTime?> _pickDateTime(BuildContext context, DateTime? current) async {
  final now = DateTime.now();
  final initial = current?.toLocal() ?? now.add(const Duration(hours: 1));
  final firstDate = DateTime(now.year, now.month, now.day);
  final date = await showDatePicker(
    context: context,
    initialDate: initial.isBefore(firstDate) ? firstDate : initial,
    firstDate: firstDate,
    lastDate: DateTime(now.year + 5, 12, 31),
  );
  if (date == null || !context.mounted) return null;
  final time = await showTimePicker(
    context: context,
    initialTime: TimeOfDay.fromDateTime(initial),
  );
  if (time == null) return null;
  return DateTime(date.year, date.month, date.day, time.hour, time.minute);
}
