import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:sharix_mobile/src/core/models/mobile_models.dart';
import 'package:sharix_mobile/src/orders/data/orders_repository.dart';
import 'package:sharix_mobile/src/orders/models/order_models.dart';

class ProviderTrackRecorder {
  ProviderTrackRecorder(this._ordersRepository);

  final OrdersRepository _ordersRepository;
  final Map<String, _ProviderTrackSession> _sessions = {};
  final Map<String, Future<void>> _operations = {};

  Future<void> retryPendingUploads({
    required MobileOrderLocationTrackConfig config,
    required String namespace,
  }) async {
    if (!config.enabled) return;
    final root = await getApplicationSupportDirectory();
    final safeNamespace = namespace.replaceAll(
      RegExp(r'[^A-Za-z0-9_.-]+'),
      '_',
    );
    final directory = Directory('${root.path}/order_tracks/$safeNamespace');
    if (!await directory.exists()) return;

    await for (final entity in directory.list()) {
      if (entity is! Directory) continue;
      final match = RegExp(r'order_(\d+)$').firstMatch(entity.path);
      if (match == null) continue;
      final orderId = int.tryParse(match.group(1) ?? '');
      if (orderId == null) continue;
      final journal = File('${entity.path}/points.jsonl');
      if (!await journal.exists()) continue;
      try {
        final order = await _ordersRepository.detail(orderId);
        final finalMarker = File('${entity.path}/final.pending');
        if (order.isFinished || await finalMarker.exists()) {
          await finalize(order: order, config: config, namespace: namespace);
        }
      } catch (_) {
        // The journal remains for the next authenticated startup.
      }
    }
  }

  Future<void> record({
    required OrderModel order,
    required GeoPoint point,
    required DateTime recordedAt,
    required MobileOrderLocationTrackConfig config,
    required String namespace,
  }) {
    return _serialized(
      _sessionKey(namespace, order.id),
      () => _recordUnlocked(
        order: order,
        point: point,
        recordedAt: recordedAt,
        config: config,
        namespace: namespace,
      ),
    );
  }

  Future<void> flush({
    required OrderModel order,
    required MobileOrderLocationTrackConfig config,
    required String namespace,
  }) {
    return _serialized(
      _sessionKey(namespace, order.id),
      () => _flushUnlocked(order: order, config: config, namespace: namespace),
    );
  }

  Future<void> finalize({
    required OrderModel order,
    required MobileOrderLocationTrackConfig config,
    required String namespace,
  }) {
    return _serialized(
      _sessionKey(namespace, order.id),
      () =>
          _finalizeUnlocked(order: order, config: config, namespace: namespace),
    );
  }

  Future<void> _recordUnlocked({
    required OrderModel order,
    required GeoPoint point,
    required DateTime recordedAt,
    required MobileOrderLocationTrackConfig config,
    required String namespace,
  }) async {
    if (!config.enabled || !order.hasDynamicLocation) return;

    final session = await _loadSession(namespace, order.id);
    final normalizedAt = recordedAt.toUtc();
    final lastPointAt = session.lastPointAt;
    if (lastPointAt != null &&
        normalizedAt.difference(lastPointAt).inSeconds <
            config.minPointIntervalSeconds) {
      return;
    }

    await session.journal.parent.create(recursive: true);
    await session.journal.writeAsString(
      '${jsonEncode({'latitude': point.latitude, 'longitude': point.longitude, if (point.accuracy != null) 'accuracy': point.accuracy, 'recorded_at': normalizedAt.toIso8601String()})}\n',
      mode: FileMode.append,
      flush: true,
    );
    session.lastPointAt = normalizedAt;

    final lastUploadAt = session.lastUploadAt;
    final lastAttemptAt = session.lastUploadAttemptAt;
    final uploadDue =
        lastUploadAt == null ||
        normalizedAt.difference(lastUploadAt).inSeconds >=
            config.uploadIntervalSeconds;
    final retryAllowed =
        lastAttemptAt == null ||
        normalizedAt.difference(lastAttemptAt).inSeconds >= 60;
    if (uploadDue && retryAllowed) {
      await _uploadUnlocked(
        order: order,
        config: config,
        session: session,
        finalized: false,
      );
    }
  }

  Future<void> _flushUnlocked({
    required OrderModel order,
    required MobileOrderLocationTrackConfig config,
    required String namespace,
  }) async {
    if (!config.enabled || !order.hasDynamicLocation) return;

    final session = await _loadSession(namespace, order.id);
    if (!await session.journal.exists()) return;
    await _uploadUnlocked(
      order: order,
      config: config,
      session: session,
      finalized: false,
    );
  }

  Future<void> _finalizeUnlocked({
    required OrderModel order,
    required MobileOrderLocationTrackConfig config,
    required String namespace,
  }) async {
    if (!config.enabled || !order.hasDynamicLocation) return;

    final session = await _loadSession(namespace, order.id);
    if (!await session.journal.exists()) return;
    await session.finalMarker.writeAsString(
      DateTime.now().toUtc().toIso8601String(),
      flush: true,
    );

    final uploaded = await _uploadUnlocked(
      order: order,
      config: config,
      session: session,
      finalized: true,
    );
    if (!uploaded) return;

    await _deleteIfExists(session.journal);
    await _deleteIfExists(session.gpx);
    await _deleteIfExists(session.uploadMarker);
    await _deleteIfExists(session.finalMarker);
    _sessions.remove(_sessionKey(namespace, order.id));
  }

  Future<bool> _uploadUnlocked({
    required OrderModel order,
    required MobileOrderLocationTrackConfig config,
    required _ProviderTrackSession session,
    required bool finalized,
  }) async {
    final points = await _readPoints(session.journal);
    if (points.isEmpty) return false;

    final gpx = _buildGpx(order, points);
    final bytes = utf8.encode(gpx);
    final maximumBytes = config.maxFileSizeMb * 1024 * 1024;
    if (bytes.length > maximumBytes) {
      throw StateError(
        'Размер GPX-трека превышает ${config.maxFileSizeMb} МБ.',
      );
    }

    await session.gpx.writeAsString(gpx, flush: true);
    session.lastUploadAttemptAt = DateTime.now().toUtc();
    await _ordersRepository.uploadProviderTrack(
      order.id,
      gpx,
      endpointTemplate: config.endpointTemplate,
      finalized: finalized,
    );
    final uploadedAt = DateTime.now().toUtc();
    session.lastUploadAt = uploadedAt;
    await session.uploadMarker.writeAsString(
      uploadedAt.toIso8601String(),
      flush: true,
    );
    return true;
  }

  Future<_ProviderTrackSession> _loadSession(
    String namespace,
    int orderId,
  ) async {
    final key = _sessionKey(namespace, orderId);
    final cached = _sessions[key];
    if (cached != null) return cached;

    final root = await getApplicationSupportDirectory();
    final safeNamespace = namespace.replaceAll(
      RegExp(r'[^A-Za-z0-9_.-]+'),
      '_',
    );
    final directory = Directory(
      '${root.path}/order_tracks/$safeNamespace/order_$orderId',
    );
    final session = _ProviderTrackSession(
      journal: File('${directory.path}/points.jsonl'),
      gpx: File('${directory.path}/provider-track.gpx'),
      uploadMarker: File('${directory.path}/last-upload.txt'),
      finalMarker: File('${directory.path}/final.pending'),
    );

    if (await session.journal.exists()) {
      final points = await _readPoints(session.journal);
      if (points.isNotEmpty) session.lastPointAt = points.last.recordedAt;
    }
    if (await session.uploadMarker.exists()) {
      session.lastUploadAt =
          DateTime.tryParse(
            (await session.uploadMarker.readAsString()).trim(),
          )?.toUtc();
    }

    _sessions[key] = session;
    return session;
  }

  Future<List<_ProviderTrackPoint>> _readPoints(File journal) async {
    if (!await journal.exists()) return const [];

    final points = <_ProviderTrackPoint>[];
    for (final line in await journal.readAsLines()) {
      final text = line.trim();
      if (text.isEmpty) continue;
      try {
        final json = jsonDecode(text) as Map<String, dynamic>;
        final latitude = (json['latitude'] as num).toDouble();
        final longitude = (json['longitude'] as num).toDouble();
        final recordedAt =
            DateTime.parse(json['recorded_at'].toString()).toUtc();
        if (latitude < -90 ||
            latitude > 90 ||
            longitude < -180 ||
            longitude > 180) {
          continue;
        }
        points.add(
          _ProviderTrackPoint(
            latitude: latitude,
            longitude: longitude,
            accuracy: (json['accuracy'] as num?)?.toDouble(),
            recordedAt: recordedAt,
          ),
        );
      } catch (_) {
        // A single damaged journal line must not discard the remaining track.
      }
    }
    points.sort((left, right) => left.recordedAt.compareTo(right.recordedAt));
    return points;
  }

  String _buildGpx(OrderModel order, List<_ProviderTrackPoint> points) {
    final metadataName = _xmlEscape('Заказ №${order.id} — трек исполнителя');
    final trackName = _xmlEscape(order.title);
    final buffer =
        StringBuffer()
          ..writeln('<?xml version="1.0" encoding="UTF-8"?>')
          ..writeln(
            '<gpx version="1.1" creator="ShariX Mobile" '
            'xmlns="http://www.topografix.com/GPX/1/1" '
            'xmlns:sharix="https://sharix-app.org/gpx/1">',
          )
          ..writeln('  <metadata>')
          ..writeln('    <name>$metadataName</name>')
          ..writeln(
            '    <time>${points.last.recordedAt.toIso8601String()}</time>',
          )
          ..writeln('  </metadata>')
          ..writeln('  <trk>')
          ..writeln('    <name>$trackName</name>')
          ..writeln('    <type>provider</type>')
          ..writeln('    <trkseg>');

    for (final point in points) {
      buffer.writeln(
        '      <trkpt lat="${point.latitude.toStringAsFixed(7)}" '
        'lon="${point.longitude.toStringAsFixed(7)}">',
      );
      buffer.writeln(
        '        <time>${point.recordedAt.toIso8601String()}</time>',
      );
      if (point.accuracy != null) {
        buffer
          ..writeln('        <extensions>')
          ..writeln(
            '          <sharix:accuracy_meters>'
            '${point.accuracy!.toStringAsFixed(1)}'
            '</sharix:accuracy_meters>',
          )
          ..writeln('        </extensions>');
      }
      buffer.writeln('      </trkpt>');
    }

    buffer
      ..writeln('    </trkseg>')
      ..writeln('  </trk>')
      ..writeln('</gpx>');
    return buffer.toString();
  }

  Future<void> _serialized(String key, Future<void> Function() operation) {
    final previous = _operations[key] ?? Future<void>.value();
    late final Future<void> next;
    next = previous.catchError((_) {}).then((_) => operation()).whenComplete(
      () {
        if (identical(_operations[key], next)) {
          _operations.remove(key);
        }
      },
    );
    _operations[key] = next;
    return next;
  }
}

class _ProviderTrackSession {
  _ProviderTrackSession({
    required this.journal,
    required this.gpx,
    required this.uploadMarker,
    required this.finalMarker,
  });

  final File journal;
  final File gpx;
  final File uploadMarker;
  final File finalMarker;
  DateTime? lastPointAt;
  DateTime? lastUploadAt;
  DateTime? lastUploadAttemptAt;
}

class _ProviderTrackPoint {
  const _ProviderTrackPoint({
    required this.latitude,
    required this.longitude,
    required this.recordedAt,
    this.accuracy,
  });

  final double latitude;
  final double longitude;
  final double? accuracy;
  final DateTime recordedAt;
}

String _sessionKey(String namespace, int orderId) => '$namespace:$orderId';

String _xmlEscape(String value) => value
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;')
    .replaceAll("'", '&apos;');

Future<void> _deleteIfExists(File file) async {
  try {
    if (await file.exists()) await file.delete();
  } catch (_) {
    // Local cleanup is best-effort after the server confirmed the final file.
  }
}
