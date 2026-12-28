import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sharix_mobile/src/location/models/address_models.dart';
import 'package:sharix_mobile/src/orders/presentation/order_address_field.dart';

void main() {
  testWidgets('locked address hides all editing actions', (tester) async {
    final controller = TextEditingController(text: 'Заданный адрес');
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: Scaffold(
            body: OrderAddressField(
              controller: controller,
              label: 'Место начала',
              prefixIcon: Icons.trip_origin,
              selection: const AddressPoint(latitude: 55.7, longitude: 37.6),
              locked: true,
              onChanged: (_) {},
              onSelected: (_) {},
              onUseCurrentLocation: () async {},
            ),
          ),
        ),
      ),
    );

    expect(find.text('Заданный адрес'), findsOneWidget);
    expect(
      find.text('Задано предыдущим экраном или предложением.'),
      findsOneWidget,
    );
    expect(find.text('Моё местоположение'), findsNothing);
    expect(find.text('Карта и поиск'), findsNothing);
    expect(find.text('Частые адреса'), findsNothing);
  });
}
