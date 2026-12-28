import 'package:flutter/material.dart';
import 'package:sharix_mobile/generated/l10n/app_localizations.dart';
import 'package:sharix_mobile/src/core/network/api_exception.dart';

class LoadingPane extends StatelessWidget {
  const LoadingPane({super.key, this.label = 'Загрузка…'});
  final String label;
  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const CircularProgressIndicator(),
        const SizedBox(height: 12),
        Text(label),
      ],
    ),
  );
}

class ErrorPane extends StatelessWidget {
  const ErrorPane({super.key, required this.error, this.onRetry});
  final Object error;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    var message = error.toString();
    if (error is ApiException) {
      final statusCode = (error as ApiException).statusCode;
      if (statusCode != null && statusCode >= 500) {
        message = AppLocalizations.of(context).serverErrorStatus(statusCode);
      }
    }

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 44),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            if (onRetry != null) ...[
              const SizedBox(height: 16),
              FilledButton.tonal(
                onPressed: onRetry,
                child: const Text('Повторить'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
