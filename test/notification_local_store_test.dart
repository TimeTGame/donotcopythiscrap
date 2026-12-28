import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sharix_mobile/src/notifications/data/notification_local_store.dart';
import 'package:sharix_mobile/src/notifications/models/notification_models.dart';

void main() {
  test(
    'notification cache and read markers are scoped by service/user',
    () async {
      final root = await Directory.systemTemp.createTemp(
        'sharix_notifications_',
      );
      addTearDown(() async {
        if (await root.exists()) await root.delete(recursive: true);
      });
      final store = NotificationLocalStore(directoryProvider: () async => root);
      final item = AppNotification.fromJson({
        'notification_id': 'n-1',
        'event': 'test',
        'created_at': '2026-08-12T10:00:00Z',
        'title': 'Title',
        'body': 'Body',
      });

      await store.write(
        'open:10',
        items: [item],
        readIds: const {'n-1', 'evicted-id'},
      );

      final sameScope = await store.read('open:10');
      final otherUser = await store.read('open:11');
      final otherService = await store.read('platform:10');

      expect(sameScope.items.map((item) => item.id), ['n-1']);
      expect(sameScope.readIds, {'n-1'});
      expect(otherUser.items, isEmpty);
      expect(otherService.items, isEmpty);
    },
  );
}
