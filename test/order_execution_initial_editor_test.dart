import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sharix_mobile/generated/l10n/app_localizations.dart';
import 'package:sharix_mobile/src/orders/models/order_execution_models.dart';
import 'package:sharix_mobile/src/orders/presentation/order_execution_initial_editor.dart';

void main() {
  Widget app(Widget child) => MaterialApp(
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(body: child),
  );

  testWidgets('fixed initial plan is presentation-only', (tester) async {
    const options = OrderExecutionCreationOptions(
      configured: true,
      available: true,
      mode: 'FIXED',
      planTitle: 'Fixed',
      serviceId: 1,
      canConfigureInitialStages: false,
      canAddCustomInitialStage: false,
      canSetInitialBlocking: false,
      canReorderInitialStages: false,
      defaultDynamicStageBlocksCompletion: false,
      maxStageCount: null,
      stages: [
        OrderExecutionTemplateOption(
          templatePublicId: 'fixed',
          code: 'fixed',
          title: 'Fixed stage',
          description: '',
          sortOrder: 10,
          createByDefault: true,
          alwaysInclude: true,
          blocksOrderCompletionByDefault: true,
          allowMultiple: false,
          maxOccurrences: 1,
          availableActions: [],
        ),
      ],
    );

    await tester.pumpWidget(
      app(
        OrderExecutionInitialEditor(
          options: options,
          stages: const [],
          enabled: true,
          onAddTemplate: (_) => fail('fixed plan must not add templates'),
          onAddCustom: (_) => fail('fixed plan must not add custom stages'),
          onRemove: (_) => fail('fixed plan must not remove stages'),
          onMove: (_, __) => fail('fixed plan must not reorder stages'),
          onBlockingChanged:
              (_, __) => fail('fixed plan must not edit blocking'),
        ),
      ),
    );

    expect(find.textContaining('Fixed stage'), findsOneWidget);
    expect(find.byIcon(Icons.add), findsNothing);
    expect(find.byIcon(Icons.add_box_outlined), findsNothing);
    expect(find.byIcon(Icons.delete_outline), findsNothing);
  });

  testWidgets('catalog exposes only template with server create action', (
    tester,
  ) async {
    const allowed = OrderExecutionTemplateOption(
      templatePublicId: 'allowed',
      code: 'allowed',
      title: 'Allowed template',
      description: '',
      sortOrder: 10,
      createByDefault: false,
      alwaysInclude: false,
      blocksOrderCompletionByDefault: false,
      allowMultiple: false,
      maxOccurrences: 1,
      availableActions: ['create'],
    );
    const forbidden = OrderExecutionTemplateOption(
      templatePublicId: 'forbidden',
      code: 'forbidden',
      title: 'Forbidden template',
      description: '',
      sortOrder: 20,
      createByDefault: false,
      alwaysInclude: false,
      blocksOrderCompletionByDefault: false,
      allowMultiple: false,
      maxOccurrences: 1,
      availableActions: [],
    );
    const options = OrderExecutionCreationOptions(
      configured: true,
      available: true,
      mode: 'CATALOG',
      planTitle: 'Catalog',
      serviceId: 1,
      canConfigureInitialStages: true,
      canAddCustomInitialStage: false,
      canSetInitialBlocking: false,
      canReorderInitialStages: false,
      defaultDynamicStageBlocksCompletion: false,
      maxStageCount: 5,
      stages: [allowed, forbidden],
    );

    await tester.pumpWidget(
      app(
        OrderExecutionInitialEditor(
          options: options,
          stages: const [],
          enabled: true,
          onAddTemplate: (_) {},
          onAddCustom: (_) {},
          onRemove: (_) {},
          onMove: (_, __) {},
          onBlockingChanged: (_, __) {},
        ),
      ),
    );

    expect(find.text('Allowed template'), findsOneWidget);
    expect(find.text('Forbidden template'), findsNothing);
  });
}
