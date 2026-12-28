import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sharix_mobile/src/core/presentation/async_widgets.dart';
import 'package:sharix_mobile/src/legal/models/legal_document_models.dart';
import 'package:sharix_mobile/src/legal/presentation/legal_document_content.dart';
import 'package:sharix_mobile/src/legal/presentation/legal_document_providers.dart';

class LegalDocumentScreen extends ConsumerWidget {
  const LegalDocumentScreen({
    super.key,
    required this.apiPath,
    required this.documentCode,
  });

  final String apiPath;
  final String documentCode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final key = LegalDocumentKey(apiPath, documentCode);
    final async = ref.watch(legalDocumentProvider(key));
    return async.when(
      loading: () => const LoadingPane(label: 'Формирование документа…'),
      error:
          (error, stack) => ErrorPane(
            error: error,
            onRetry: () => ref.invalidate(legalDocumentProvider(key)),
          ),
      data: (result) {
        if (!result.enabled || result.document == null) {
          return _UnavailableDocument(
            message:
                result.reason.isEmpty
                    ? 'Правовой документ недоступен.'
                    : result.reason,
          );
        }
        final document = result.document!;
        if (!document.available) {
          return _UnavailableDocument(
            message:
                document.unavailableReason.isEmpty
                    ? 'Документ пока не может быть сформирован.'
                    : document.unavailableReason,
          );
        }
        return _DocumentBody(document: document);
      },
    );
  }
}

class _UnavailableDocument extends StatelessWidget {
  const _UnavailableDocument({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.info_outline, size: 52),
          const SizedBox(height: 16),
          Text(message, textAlign: TextAlign.center),
        ],
      ),
    ),
  );
}

class _DocumentBody extends StatelessWidget {
  const _DocumentBody({required this.document});

  final LegalDocument document;

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(16),
    children: [
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.description_outlined, size: 30),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              document.title,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
          ),
        ],
      ),
      if (document.description.isNotEmpty) ...[
        const SizedBox(height: 8),
        Text(document.description),
      ],
      if (document.isDraft) ...[
        const SizedBox(height: 12),
        const Card(
          child: ListTile(
            leading: Icon(Icons.warning_amber_outlined),
            title: Text('Черновик документа'),
            subtitle: Text(
              'Документ содержит незаполненные обязательные сведения и '
              'показан только пользователю с административными правами.',
            ),
          ),
        ),
      ],
      for (final warning in document.warnings) ...[
        const SizedBox(height: 8),
        Card(
          child: ListTile(
            leading: const Icon(Icons.info_outline),
            title: Text(warning),
          ),
        ),
      ],
      for (final error in document.errors) ...[
        const SizedBox(height: 8),
        Card(
          child: ListTile(
            leading: const Icon(Icons.error_outline),
            title: Text(error),
          ),
        ),
      ],
      const SizedBox(height: 16),
      Align(
        alignment: Alignment.centerRight,
        child: OutlinedButton.icon(
          onPressed: () async {
            await Clipboard.setData(ClipboardData(text: document.content));
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Текст документа скопирован')),
              );
            }
          },
          icon: const Icon(Icons.copy_outlined),
          label: const Text('Скопировать текст'),
        ),
      ),
      const SizedBox(height: 12),
      Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: SelectionArea(
            child: LegalDocumentContent(
              source: document.content,
              contentFormat: document.contentFormat,
            ),
          ),
        ),
      ),
    ],
  );
}
