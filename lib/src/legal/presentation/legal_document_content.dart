import 'package:flutter/material.dart';
import 'package:sharix_mobile/src/legal/presentation/document_link_text.dart';
import 'package:sharix_mobile/src/legal/presentation/dokuwiki_document.dart';

class LegalDocumentContent extends StatelessWidget {
  const LegalDocumentContent({
    super.key,
    required this.source,
    required this.contentFormat,
  });

  final String source;
  final String contentFormat;

  @override
  Widget build(BuildContext context) {
    if (source.trim().isEmpty) {
      return const Text('Содержимое документа отсутствует.');
    }
    if (contentFormat.trim().toLowerCase() == 'dokuwiki') {
      return DokuWikiDocument(source: source);
    }
    return DocumentLinkText(
      source: source,
      style: Theme.of(context).textTheme.bodyMedium?.copyWith(height: 1.45),
    );
  }
}
