import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sharix_mobile/generated/l10n/app_localizations.dart';
import 'package:sharix_mobile/src/orders/models/order_execution_models.dart';
import 'package:sharix_mobile/src/orders/presentation/order_execution_screen.dart';

void main() {
  testWidgets('stage card renders only server-provided controls', (
    tester,
  ) async {
    const stage = OrderExecutionStage(
      publicId: 'stage-1',
      templatePublicId: '',
      title: 'Stage',
      description: '',
      status: 'PENDING',
      completed: false,
      blocksOrderCompletion: false,
      source: 'CLIENT',
      visibilityCode: 'PARTICIPANTS',
      sortOrder: 10,
      createdAt: null,
      completedAt: null,
      checklist: [],
      comments: [],
      places: [],
      availableActions: ['comment'],
    );

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: OrderExecutionStageCard(
            stage: stage,
            enabled: true,
            onAction: (_, __) {},
            onComment: () {},
          ),
        ),
      ),
    );

    expect(find.byKey(const ValueKey('stage-stage-1-comment')), findsOneWidget);
    expect(find.byKey(const ValueKey('stage-stage-1-complete')), findsNothing);
    expect(find.byKey(const ValueKey('stage-stage-1-reopen')), findsNothing);
    expect(find.byKey(const ValueKey('stage-stage-1-blocking')), findsNothing);
  });
}
