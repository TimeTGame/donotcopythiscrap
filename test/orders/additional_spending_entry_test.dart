import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sharix_mobile/generated/l10n/app_localizations.dart';
import 'package:sharix_mobile/src/orders/models/additional_spending_models.dart';
import 'package:sharix_mobile/src/orders/presentation/additional_spending_entry.dart';
import 'package:sharix_mobile/src/orders/presentation/order_providers.dart';

AdditionalSpendingSnapshot snapshot({
  List<String> actions = const [],
  bool history = false,
}) => AdditionalSpendingSnapshot.fromJson({
  'order_id': 42,
  'ticket_id': 7,
  'available_actions': actions,
  'purchases': [
    if (history) {'public_id': 'expense-1', 'state': 'CONFIRMED'},
  ],
});

Widget app() => MaterialApp(
  localizationsDelegates: const [
    AppLocalizations.delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ],
  supportedLocales: AppLocalizations.supportedLocales,
  home: const Scaffold(body: AdditionalSpendingEntry(orderId: 42)),
);

void main() {
  testWidgets('inapplicable order has no expenses entry', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          additionalSpendingProvider(
            42,
          ).overrideWith((ref) async => snapshot()),
        ],
        child: app(),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('order-additional-spending')),
      findsNothing,
    );
  });

  testWidgets('client can open policy even before any expense is recorded', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          additionalSpendingProvider(42).overrideWith(
            (ref) async =>
                snapshot(actions: [AdditionalSpendingAction.updatePolicy]),
          ),
        ],
        child: app(),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('order-additional-spending')),
      findsOneWidget,
    );
  });

  testWidgets('provider with server permission can add an expense', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          additionalSpendingProvider(42).overrideWith(
            (ref) async =>
                snapshot(actions: [AdditionalSpendingAction.createPurchase]),
          ),
        ],
        child: app(),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('order-additional-spending')),
      findsOneWidget,
    );
  });

  testWidgets('closed order retains read-only expense history', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          additionalSpendingProvider(
            42,
          ).overrideWith((ref) async => snapshot(history: true)),
        ],
        child: app(),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('order-additional-spending')),
      findsOneWidget,
    );
  });

  testWidgets(
    'loading does not advertise permission and rebuilds share one request',
    (tester) async {
      final pending = Completer<AdditionalSpendingSnapshot>();
      var reads = 0;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            additionalSpendingProvider(42).overrideWith((ref) {
              reads++;
              return pending.future;
            }),
          ],
          child: app(),
        ),
      );
      await tester.pump();
      expect(
        find.byKey(const ValueKey('order-additional-spending')),
        findsNothing,
      );
      pending.complete(
        snapshot(actions: [AdditionalSpendingAction.createPurchase]),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('order-additional-spending')),
        findsOneWidget,
      );
      await tester.pump();
      expect(reads, 1);
    },
  );

  testWidgets(
    'unavailable optional endpoint does not advertise the expenses screen',
    (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            additionalSpendingProvider(
              42,
            ).overrideWith((ref) async => throw Exception('unavailable')),
          ],
          child: app(),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('order-additional-spending')),
        findsNothing,
      );
    },
  );
}
