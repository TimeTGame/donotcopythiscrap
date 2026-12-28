import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sharix_mobile/src/core/presentation/async_widgets.dart';
import 'package:sharix_mobile/src/legal/models/legal_document_models.dart';
import 'package:sharix_mobile/src/legal/presentation/legal_document_providers.dart';

class LegalDocumentsScreen extends ConsumerWidget {
  const LegalDocumentsScreen({
    super.key,
    required this.apiPath,
    required this.routePath,
    required this.emptyMessage,
  });

  final String apiPath;
  final String routePath;
  final String emptyMessage;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final key = LegalDocumentCollectionKey(apiPath);
    final async = ref.watch(legalDocumentsProvider(key));
    return async.when(
      loading: () => const LoadingPane(),
      error:
          (error, stack) => ErrorPane(
            error: error,
            onRetry: () => ref.invalidate(legalDocumentsProvider(key)),
          ),
      data: (collection) {
        if (!collection.enabled) {
          return _EmptyLegalDocuments(
            message:
                collection.reason.isEmpty
                    ? 'Правовые документы в этом сервисе не подключены.'
                    : collection.reason,
          );
        }
        if (collection.documents.isEmpty) {
          return _EmptyLegalDocuments(message: emptyMessage);
        }
        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: collection.documents.length,
          separatorBuilder: (_, __) => const SizedBox(height: 8),
          itemBuilder: (context, index) {
            final document = collection.documents[index];
            return Card(
              child: ListTile(
                leading: Icon(_iconForKind(document.kind)),
                title: Text(document.title),
                subtitle: Text(
                  document.available
                      ? document.description
                      : document.unavailableReason.isEmpty
                      ? 'Документ пока недоступен.'
                      : document.unavailableReason,
                ),
                trailing: const Icon(Icons.chevron_right),
                enabled: document.available,
                onTap:
                    document.available
                        ? () => context.push(
                          '$routePath/${Uri.encodeComponent(document.code)}',
                        )
                        : null,
              ),
            );
          },
        );
      },
    );
  }

  IconData _iconForKind(String kind) => switch (kind) {
    'order_terms' => Icons.receipt_long_outlined,
    'category_rules' => Icons.rule_folder_outlined,
    'service_agreement' => Icons.handshake_outlined,
    'user_agreement' => Icons.assignment_ind_outlined,
    _ => Icons.description_outlined,
  };
}

class _EmptyLegalDocuments extends StatelessWidget {
  const _EmptyLegalDocuments({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.description_outlined, size: 52),
          const SizedBox(height: 16),
          Text(message, textAlign: TextAlign.center),
        ],
      ),
    ),
  );
}
