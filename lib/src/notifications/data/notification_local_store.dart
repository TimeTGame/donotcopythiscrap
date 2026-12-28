import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:sharix_mobile/src/core/utils/json.dart';
import 'package:sharix_mobile/src/notifications/models/notification_models.dart';

class NotificationLocalSnapshot {
  const NotificationLocalSnapshot({
    this.items = const [],
    this.readIds = const {},
  });

  final List<AppNotification> items;
  final Set<String> readIds;
}

class NotificationLocalStore {
  NotificationLocalStore({Future<Directory> Function()? directoryProvider})
    : _directoryProvider = directoryProvider ?? getApplicationSupportDirectory;

  final Future<Directory> Function() _directoryProvider;

  Future<NotificationLocalSnapshot> read(String scope) async {
    try {
      final file = await _file(scope);
      if (!await file.exists()) return const NotificationLocalSnapshot();
      final decoded = jsonDecode(await file.readAsString());
      final json = jsonMap(decoded);
      final items = <AppNotification>[];
      for (final raw in jsonList(json['items'])) {
        final itemJson = jsonMap(raw);
        final sourceJid = jsonString(itemJson.remove('_source_jid'));
        final item = AppNotification.fromJson(itemJson, sourceJid: sourceJid);
        if (item.isValid) items.add(item);
      }
      final readIds =
          jsonList(json['read_ids'])
              .map((item) => item.toString())
              .where((item) => item.isNotEmpty)
              .toSet();
      return NotificationLocalSnapshot(items: items, readIds: readIds);
    } catch (_) {
      // The cache is disposable. XMPP MAM remains the canonical history.
      return const NotificationLocalSnapshot();
    }
  }

  Future<void> write(
    String scope, {
    required List<AppNotification> items,
    required Set<String> readIds,
  }) async {
    try {
      final file = await _file(scope);
      await file.parent.create(recursive: true);
      final visibleIds = items.map((item) => item.id).toSet();
      final retainedReadIds =
          readIds.where(visibleIds.contains).toList()..sort();
      final payload = jsonEncode({
        'version': 1,
        'items': items.map((item) => item.toJson()).toList(),
        'read_ids': retainedReadIds,
      });
      final temporary = File('${file.path}.tmp');
      await temporary.writeAsString(payload, flush: true);
      if (await file.exists()) await file.delete();
      await temporary.rename(file.path);
    } catch (_) {
      // Local cache persistence must never affect XMPP or business actions.
    }
  }

  Future<File> _file(String scope) async {
    final root = await _directoryProvider();
    final safeScope = scope.replaceAll(RegExp(r'[^A-Za-z0-9_.-]'), '_');
    return File('${root.path}/notifications/notifications_v1_$safeScope.json');
  }
}
