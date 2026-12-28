import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sharix_mobile/generated/l10n/app_localizations.dart';
import 'package:sharix_mobile/src/core/providers/core_providers.dart';
import 'package:sharix_mobile/src/provider/data/provider_models.dart';
import 'package:sharix_mobile/src/provider/presentation/provider_providers.dart';

class ProviderAvailabilityAppBarControls extends ConsumerStatefulWidget {
  const ProviderAvailabilityAppBarControls({super.key});

  @override
  ConsumerState<ProviderAvailabilityAppBarControls> createState() =>
      _ProviderAvailabilityAppBarControlsState();
}

class _ProviderAvailabilityAppBarControlsState
    extends ConsumerState<ProviderAvailabilityAppBarControls> {
  bool _busy = false;

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(providerAvailabilityProvider);
    return async.when(
      loading:
          () => const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: Center(
              child: SizedBox.square(
                dimension: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
          ),
      error:
          (_, __) => IconButton(
            tooltip: 'Повторить загрузку доступности',
            onPressed: () => ref.invalidate(providerAvailabilityProvider),
            icon: const Icon(Icons.sync_problem_outlined),
          ),
      data:
          (summary) => Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextButton(
                onPressed:
                    !_busy && summary.hasActiveOffers
                        ? () => _changeGap(context, summary)
                        : null,
                child:
                    summary.gapIsMixed
                        ? Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text('Gap:'),
                            const SizedBox(width: 4),
                            Tooltip(
                              message:
                                  AppLocalizations.of(
                                    context,
                                  ).providerGapMixedTooltip,
                              child: const Icon(Icons.tune, size: 18),
                            ),
                          ],
                        )
                        : Text('Gap: ${summary.gap ?? 0}'),
              ),
              Tooltip(
                message:
                    summary.availabilityIsMixed
                        ? 'Доступность различается. Переключатель применит одно состояние ко всем активным предложениям.'
                        : summary.available
                        ? 'Все активные предложения Online'
                        : 'Все активные предложения Offline',
                child: Transform.scale(
                  scale: .82,
                  child: Switch.adaptive(
                    value: summary.available,
                    onChanged:
                        !_busy && summary.hasActiveOffers
                            ? (value) => _setAvailable(context, value)
                            : null,
                  ),
                ),
              ),
              const SizedBox(width: 4),
            ],
          ),
    );
  }

  Future<void> _changeGap(
    BuildContext context,
    ProviderAvailabilitySummary summary,
  ) async {
    final value = await showProviderGapDialog(
      context,
      initialValue: summary.gap,
      mixed: summary.gapIsMixed,
      title: 'Gap для всех предложений',
    );
    if (value == null || !mounted) return;
    await _run(
      context,
      () => ref.read(providerRepositoryProvider).updateAll(gap: value),
    );
  }

  Future<void> _setAvailable(BuildContext context, bool value) => _run(
    context,
    () => ref.read(providerRepositoryProvider).updateAll(available: value),
  );

  Future<void> _run(
    BuildContext context,
    Future<Object?> Function() action,
  ) async {
    setState(() => _busy = true);
    try {
      await action();
      invalidateProviderAvailability(ref);
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.toString())));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }
}

Future<int?> showProviderGapDialog(
  BuildContext context, {
  required int? initialValue,
  required bool mixed,
  required String title,
}) {
  var input = mixed ? '' : '${initialValue ?? 0}';
  String? errorText;

  return showDialog<int>(
    context: context,
    builder:
        (dialogContext) => StatefulBuilder(
          builder: (context, setDialogState) {
            int? parsedValue() {
              final parsed = int.tryParse(input.trim());
              if (parsed != null) return parsed;
              setDialogState(() => errorText = 'Введите целое число минут');
              return null;
            }

            void submit() {
              final parsed = parsedValue();
              if (parsed != null) Navigator.pop(dialogContext, parsed);
            }

            return AlertDialog(
              title: Text(title),
              content: TextFormField(
                initialValue: input,
                autofocus: true,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: InputDecoration(
                  labelText: 'Минуты',
                  hintText: mixed ? 'Укажите единое значение' : null,
                  errorText: errorText,
                ),
                onChanged: (value) {
                  input = value;
                  if (errorText != null) {
                    setDialogState(() => errorText = null);
                  }
                },
                onFieldSubmitted: (_) => submit(),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Отмена'),
                ),
                FilledButton(onPressed: submit, child: const Text('Сохранить')),
              ],
            );
          },
        ),
  );
}
