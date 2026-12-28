import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sharix_mobile/src/legal/presentation/legal_document_content.dart';

void main() {
  testWidgets('renders absolute links in plain text as link widgets', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: LegalDocumentContent(
            source: 'Документ: https://example.org/contract',
            contentFormat: 'plain_text',
          ),
        ),
      ),
    );

    expect(find.textContaining('https://example.org/contract'), findsOneWidget);
    final richTexts = tester.widgetList<RichText>(find.byType(RichText));
    expect(richTexts.any((item) => _hasTapRecognizer(item.text)), isTrue);
  });

  testWidgets('renders DokuWiki link label', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: LegalDocumentContent(
            source: '[[https://example.org/contract|Открыть договор]]',
            contentFormat: 'dokuwiki',
          ),
        ),
      ),
    );

    expect(find.text('Открыть договор'), findsOneWidget);
  });
}

bool _hasTapRecognizer(InlineSpan span) {
  if (span is! TextSpan) return false;
  if (span.recognizer is TapGestureRecognizer) return true;
  return span.children?.any(_hasTapRecognizer) ?? false;
}
