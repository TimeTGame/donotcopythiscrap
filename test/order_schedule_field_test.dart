import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sharix_mobile/generated/l10n/app_localizations.dart';
import 'package:sharix_mobile/src/orders/presentation/order_schedule_field.dart';

void main() {
  Widget buildField({required OrderScheduleMode mode}) {
    return MaterialApp(
      locale: const Locale('ru'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: OrderScheduleField(
          mode: mode,
          start: DateTime(2026, 8, 5, 12, 30),
          includeFinish: mode == OrderScheduleMode.scheduled,
          finish: DateTime(2026, 8, 5, 14),
          onModeChanged: (_) {},
          onStartChanged: (_) {},
          onIncludeFinishChanged: (_) {},
          onFinishChanged: (_) {},
        ),
      ),
    );
  }

  testWidgets('hides date fields for ASAP mode', (tester) async {
    await tester.pumpWidget(buildField(mode: OrderScheduleMode.now));

    expect(find.text('Сейчас'), findsOneWidget);
    expect(find.text('Начало заказа'), findsNothing);
    expect(find.text('Желаемое завершение'), findsNothing);
  });

  testWidgets('shows start and desired finish for scheduled mode', (
    tester,
  ) async {
    await tester.pumpWidget(buildField(mode: OrderScheduleMode.scheduled));

    expect(find.text('Начало заказа'), findsOneWidget);
    expect(find.text('Указать желаемое завершение'), findsOneWidget);
    expect(find.text('Желаемое завершение'), findsOneWidget);
  });

  testWidgets('hides manual finish when tariff duration is configured', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ru'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: OrderScheduleField(
            mode: OrderScheduleMode.scheduled,
            start: DateTime(2026, 8, 5, 12, 30),
            includeFinish: true,
            finish: DateTime(2026, 8, 5, 14),
            allowFinish: false,
            onModeChanged: (_) {},
            onStartChanged: (_) {},
            onIncludeFinishChanged: (_) {},
            onFinishChanged: (_) {},
          ),
        ),
      ),
    );

    expect(find.text('Начало заказа'), findsOneWidget);
    expect(find.text('Указать желаемое завершение'), findsNothing);
    expect(find.text('Желаемое завершение'), findsNothing);
  });

  testWidgets('shows lock notice for prefilled schedule', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ru'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: OrderScheduleField(
            mode: OrderScheduleMode.scheduled,
            start: DateTime(2026, 8, 5, 12, 30),
            includeFinish: true,
            finish: DateTime(2026, 8, 5, 14),
            modeLocked: true,
            startLocked: true,
            finishLocked: true,
            onModeChanged: (_) {},
            onStartChanged: (_) {},
            onIncludeFinishChanged: (_) {},
            onFinishChanged: (_) {},
          ),
        ),
      ),
    );

    expect(find.text('Поля времени с замком нельзя изменить.'), findsOneWidget);
    expect(find.byIcon(Icons.lock_outline), findsWidgets);
  });
}
