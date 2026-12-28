import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sharix_mobile/src/core/providers/base_providers.dart';
import 'package:sharix_mobile/src/legal/data/legal_documents_repository.dart';
import 'package:sharix_mobile/src/legal/models/legal_document_models.dart';

final legalDocumentsRepositoryProvider = Provider<LegalDocumentsRepository>(
  (ref) => LegalDocumentsRepository(ref.watch(apiClientProvider)),
);

final legalDocumentsProvider = FutureProvider.autoDispose.family<
  LegalDocumentCollection,
  LegalDocumentCollectionKey
>((ref, key) => ref.watch(legalDocumentsRepositoryProvider).list(key.apiPath));

final legalDocumentProvider = FutureProvider.autoDispose
    .family<LegalDocumentResult, LegalDocumentKey>(
      (ref, key) => ref
          .watch(legalDocumentsRepositoryProvider)
          .document(key.apiPath, key.code),
    );
