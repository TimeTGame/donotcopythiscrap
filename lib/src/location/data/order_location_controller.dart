import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:sharix_mobile/src/auth/data/session_controller.dart';
import 'package:sharix_mobile/src/core/models/mobile_models.dart';
import 'package:sharix_mobile/src/core/providers/core_providers.dart';
import 'package:sharix_mobile/src/location/data/location_providers.dart';
import 'package:sharix_mobile/src/location/models/order_location_models.dart';
import 'package:sharix_mobile/src/messaging/data/messaging_controller.dart';
import 'package:sharix_mobile/src/messaging/models/messaging_models.dart';
import 'package:sharix_mobile/src/orders/models/order_models.dart';
import 'package:uuid/uuid.dart';

class OrderLocationSharingState {
  const OrderLocationSharingState({this.statuses = const {}});

  final Map<String, OrderLocationSharingStatus> statuses;

  OrderLocationSharingStatus? statusFor(
    int orderId,
    OrderLocationParty party,
  ) => statuses[_targetKey(orderId, party)];

  OrderLocationSharingState withStatus(
    int orderId,
    OrderLocationSharingStatus status,
  ) {
    return OrderLocationSharingState(
      statuses: {...statuses, _targetKey(orderId, status.party): status},
    );
  }

  OrderLocationSharingState withoutStatus(
    int orderId,
    OrderLocationParty party,
  ) {
    final values = Map<String, OrderLocationSharingStatus>.from(statuses)
      ..remove(_targetKey(orderId, party));
    return OrderLocationSharingState(statuses: values);
  }
}

class OrderLocationSharingController
    extends Notifier<OrderLocationSharingState> {
  final Map<String, _ShareTarget> _targets = {};
  final Map<int, _TrackTarget> _trackTargets = {};
  final Map<String, bool> _preferences = {};
  final Set<String> _loadedPreferences = {};
  final Map<String, DateTime> _lastSentAt = {};
  final Map<int, Timer> _roomRetryTimers = {};
  final Map<int, int> _roomRetryAttempts = {};
  final Map<int, String> _roomRetryFingerprints = {};
  GeoPoint? _lastPosition;
  DateTime? _lastPositionRecordedAt;
  Timer? _pulseTimer;
  DateTime? _lastOrderRefreshAt;
  bool _trackingUpdateInProgress = false;
  bool _orderRefreshInProgress = false;

  @override
  OrderLocationSharingState build() {
    ref.onDispose(() {
      _pulseTimer?.cancel();
      for (final timer in _roomRetryTimers.values) {
        timer.cancel();
      }
      unawaited(ref.read(locationServiceProvider).stopTracking());
    });
    return const OrderLocationSharingState();
  }

  Future<void> synchronizeOrders(Iterable<OrderModel> orders) async {
    final context = _runtimeContext();
    if (context.userId > 0 && context.config.track.enabled) {
      unawaited(
        ref
            .read(providerTrackRecorderProvider)
            .retryPendingUploads(
              config: context.config.track,
              namespace: _trackNamespace(context),
            )
            .catchError((_) {}),
      );
    }
    final seen = <String>{};
    final seenOrderIds = <int>{};
    for (final order in orders) {
      seenOrderIds.add(order.id);
      final party = _currentParty(order);
      if (party != null) seen.add(_targetKey(order.id, party));
      await synchronizeOrder(order);
    }
    final stale = _targets.keys.where((key) => !seen.contains(key)).toList();
    for (final key in stale) {
      await _deactivate(key, notify: true, removeStatus: true);
    }
    final staleTracks =
        _trackTargets.keys
            .where((orderId) => !seenOrderIds.contains(orderId))
            .toList();
    for (final orderId in staleTracks) {
      await _removeTrackTarget(orderId);
    }
    await _ensureTracking();
  }

  Future<void> synchronizeOrder(OrderModel order) async {
    final fingerprint =
        '${order.statusCode.toUpperCase()}|${order.provider?.id ?? 0}';
    if (_roomRetryFingerprints[order.id] != fingerprint) {
      _clearRoomRetry(order.id);
      _roomRetryFingerprints[order.id] = fingerprint;
    }
    final context = _runtimeContext();
    final party = _currentParty(order);
    await _synchronizeTrackTarget(order, party, context);
    if (party == null) {
      await stopOrder(order.id);
      return;
    }
    final key = _targetKey(order.id, party);

    if (!context.available ||
        !order.isLocationSharingActive ||
        order.provider == null) {
      _clearRoomRetry(order.id);
      await _deactivate(key, notify: true, removeStatus: false);
      _setStatus(
        order.id,
        OrderLocationSharingStatus(
          party: party,
          enabled: false,
          active: false,
          working: false,
          precision: null,
          message:
              context.available
                  ? 'Передача доступна только в активной части заказа.'
                  : context.reason,
        ),
      );
      await _ensureTracking();
      return;
    }

    try {
      await _joinLocationRoom(order, context);
      _clearRoomRetry(order.id);
      _roomRetryFingerprints[order.id] = fingerprint;
    } catch (_) {
      await _deactivate(key, notify: false, removeStatus: false);
      _setStatus(
        order.id,
        OrderLocationSharingStatus(
          party: party,
          enabled: false,
          active: false,
          working: true,
          precision: null,
          message: 'Не удалось подключиться к геолокационной комнате.',
        ),
      );
      _scheduleRoomJoinRetry(order, context);
      await _ensureTracking();
      return;
    }
    final desired = await _loadPreference(order, party, context);
    final precision = order.locationPrecisionAt(context.config);
    _setStatus(
      order.id,
      OrderLocationSharingStatus(
        party: party,
        enabled: desired,
        active: _targets.containsKey(key),
        working: false,
        precision: desired ? precision : null,
        message: _statusMessage(order, party, desired, precision),
      ),
    );

    if (desired) {
      _targets[key] = _ShareTarget(
        order: order,
        party: party,
        config: context.config,
        roomJid: _roomJid(order.id, context),
        userId: context.userId,
        uid: context.uid,
      );
    } else {
      await _deactivate(key, notify: true, removeStatus: false);
    }
    await _ensureTracking();
  }

  Future<void> setSharing(OrderModel order, bool enabled) async {
    final context = _runtimeContext();
    final party = _currentParty(order);
    if (party == null) {
      throw StateError('Пользователь не является участником этого заказа.');
    }
    if (!context.available ||
        !order.isLocationSharingActive ||
        order.provider == null) {
      throw StateError(
        context.available
            ? 'Передача геопозиции сейчас недоступна.'
            : context.reason,
      );
    }

    final key = _targetKey(order.id, party);
    final current = state.statusFor(order.id, party);
    _setStatus(
      order.id,
      (current ??
              OrderLocationSharingStatus(
                party: party,
                enabled: enabled,
                active: false,
                working: false,
                precision: null,
                message: '',
              ))
          .copyWith(enabled: enabled, working: true, message: ''),
    );

    _preferences[key] = enabled;
    _loadedPreferences.add(key);
    await ref
        .read(secureStorageProvider)
        .writeLocalValue(
          _preferenceStorageKey(context, order.id, party),
          enabled ? '1' : '0',
        );

    if (!enabled) {
      await _deactivate(key, notify: true, removeStatus: false);
      _setStatus(
        order.id,
        OrderLocationSharingStatus(
          party: party,
          enabled: false,
          active: false,
          working: false,
          precision: null,
          message: 'Передача геопозиции выключена.',
        ),
      );
      await _ensureTracking();
      return;
    }

    try {
      await _joinLocationRoom(order, context);
      _clearRoomRetry(order.id);
    } catch (_) {
      _setStatus(
        order.id,
        OrderLocationSharingStatus(
          party: party,
          enabled: true,
          active: false,
          working: true,
          precision: null,
          message: 'Не удалось подключиться к геолокационной комнате.',
        ),
      );
      _scheduleRoomJoinRetry(order, context);
      return;
    }
    final precision = order.locationPrecisionAt(context.config);
    _targets[key] = _ShareTarget(
      order: order,
      party: party,
      config: context.config,
      roomJid: _roomJid(order.id, context),
      userId: context.userId,
      uid: context.uid,
    );
    _setStatus(
      order.id,
      OrderLocationSharingStatus(
        party: party,
        enabled: true,
        active: false,
        working: true,
        precision: precision,
        message: 'Запрашивается доступ к геопозиции…',
      ),
    );
    await _ensureTracking(forceImmediate: true);
  }

  OrderLocationParty? partyForOrder(OrderModel order) => _currentParty(order);

  Future<void> stopOrder(int orderId, {bool notify = true}) async {
    _clearRoomRetry(orderId);
    _roomRetryFingerprints.remove(orderId);
    final keys =
        _targets.entries
            .where((entry) => entry.value.order.id == orderId)
            .map((entry) => entry.key)
            .toList();
    for (final key in keys) {
      await _deactivate(key, notify: notify, removeStatus: true);
    }
    await _removeTrackTarget(orderId);
    await _ensureTracking();
  }

  Future<void> stopAll({bool notify = true}) async {
    _pulseTimer?.cancel();
    _pulseTimer = null;
    for (final timer in _roomRetryTimers.values) {
      timer.cancel();
    }
    _roomRetryTimers.clear();
    _roomRetryAttempts.clear();
    _roomRetryFingerprints.clear();
    for (final key in _targets.keys.toList()) {
      await _deactivate(key, notify: notify, removeStatus: true);
    }
    for (final orderId in _trackTargets.keys.toList()) {
      await _removeTrackTarget(orderId);
    }
    _targets.clear();
    _trackTargets.clear();
    _lastSentAt.clear();
    _lastPosition = null;
    _lastPositionRecordedAt = null;
    _lastOrderRefreshAt = null;
    await ref.read(locationServiceProvider).stopTracking();
  }

  Future<void> _synchronizeTrackTarget(
    OrderModel order,
    OrderLocationParty? party,
    _OrderLocationRuntimeContext context,
  ) async {
    final eligible =
        context.trackAvailable &&
        party == OrderLocationParty.provider &&
        order.provider != null &&
        order.hasDynamicLocation;
    if (!eligible) {
      await _removeTrackTarget(order.id);
      return;
    }

    if (order.isFinished) {
      _trackTargets.remove(order.id);
      try {
        await ref
            .read(providerTrackRecorderProvider)
            .finalize(
              order: order,
              config: context.config.track,
              namespace: _trackNamespace(context),
            );
      } catch (_) {
        // The local journal and final.pending marker remain for a later retry.
      }
      return;
    }

    if (!order.isLocationSharingActive) {
      await _removeTrackTarget(order.id);
      return;
    }

    _trackTargets[order.id] = _TrackTarget(
      order: order,
      config: context.config,
      trackNamespace: _trackNamespace(context),
    );
  }

  Future<void> _removeTrackTarget(int orderId) async {
    final target = _trackTargets.remove(orderId);
    if (target == null) return;
    try {
      await ref
          .read(providerTrackRecorderProvider)
          .flush(
            order: target.order,
            config: target.config.track,
            namespace: target.trackNamespace,
          );
    } catch (_) {
      // The local journal remains available for a later authenticated retry.
    }
  }

  void _scheduleRoomJoinRetry(
    OrderModel order,
    _OrderLocationRuntimeContext context,
  ) {
    if (_roomRetryTimers.containsKey(order.id)) return;
    const delays = <Duration>[
      Duration(seconds: 2),
      Duration(seconds: 4),
      Duration(seconds: 8),
      Duration(seconds: 15),
    ];
    final attempt = _roomRetryAttempts[order.id] ?? 0;
    if (attempt >= delays.length) return;
    final delay = delays[attempt];
    _roomRetryAttempts[order.id] = attempt + 1;
    ref
        .read(messagingControllerProvider.notifier)
        .recordOrderLocationTransportDiagnostic(
          orderId: order.id,
          roomJid: _roomJid(order.id, context),
          operation: 'join_retry',
          result: 'scheduled',
          details: {'attempt': attempt + 1, 'retry_seconds': delay.inSeconds},
        );
    _roomRetryTimers[order.id] = Timer(delay, () {
      _roomRetryTimers.remove(order.id);
      unawaited(synchronizeOrder(order));
    });
  }

  void _clearRoomRetry(int orderId) {
    _roomRetryTimers.remove(orderId)?.cancel();
    _roomRetryAttempts.remove(orderId);
  }

  Future<void> _joinLocationRoom(
    OrderModel order,
    _OrderLocationRuntimeContext context,
  ) async {
    final messaging = ref.read(messagingControllerProvider.notifier);
    final roomJid = _roomJid(order.id, context);
    messaging.recordOrderLocationTransportDiagnostic(
      orderId: order.id,
      roomJid: roomJid,
      operation: 'join',
      result: 'started',
    );
    try {
      await messaging.connect();
      await messaging.join(roomJid);
      messaging.recordOrderLocationTransportDiagnostic(
        orderId: order.id,
        roomJid: roomJid,
        operation: 'join',
        result: 'success',
      );
    } catch (error) {
      messaging.recordOrderLocationTransportDiagnostic(
        orderId: order.id,
        roomJid: roomJid,
        operation: 'join',
        result: 'failed',
        error: error.toString(),
      );
      rethrow;
    }
  }

  Future<bool> _loadPreference(
    OrderModel order,
    OrderLocationParty party,
    _OrderLocationRuntimeContext context,
  ) async {
    final key = _targetKey(order.id, party);
    if (_loadedPreferences.contains(key)) return _preferences[key] ?? false;
    final stored = await ref
        .read(secureStorageProvider)
        .readLocalValue(_preferenceStorageKey(context, order.id, party));
    final value = switch (stored) {
      '1' => true,
      '0' => false,
      _ => party == OrderLocationParty.provider && order.hasDynamicLocation,
    };
    _preferences[key] = value;
    _loadedPreferences.add(key);
    return value;
  }

  Future<void> _ensureTracking({bool forceImmediate = false}) async {
    if (_trackingUpdateInProgress) return;
    _trackingUpdateInProgress = true;
    try {
      if (_targets.isEmpty && _trackTargets.isEmpty) {
        _pulseTimer?.cancel();
        _pulseTimer = null;
        _lastPosition = null;
        _lastPositionRecordedAt = null;
        await ref.read(locationServiceProvider).stopTracking();
        return;
      }

      final now = DateTime.now();
      final intervals = <int>[
        for (final target in _targets.values)
          target.order.locationPrecisionAt(target.config, now: now) ==
                  OrderLocationPrecision.precise
              ? target.config.preciseIntervalSeconds
              : target.config.preStartIntervalSeconds,
        for (final target in _trackTargets.values)
          target.order.locationPrecisionAt(target.config, now: now) ==
                  OrderLocationPrecision.precise
              ? target.config.track.minPointIntervalSeconds
              : target.config.preStartIntervalSeconds,
      ];
      final distances = <int>[
        for (final target in _targets.values)
          target.config.distanceFilterMeters,
        for (final target in _trackTargets.values)
          target.config.distanceFilterMeters,
      ];
      final interval = intervals.reduce(math.min);
      final distance = distances.reduce(math.min);

      final service = ref.read(locationServiceProvider);
      final started = await service.startTracking(
        intervalSeconds: interval,
        distanceFilterMeters: distance,
        onPosition: (position) {
          _lastPosition = GeoPoint(
            latitude: position.latitude,
            longitude: position.longitude,
            accuracy: position.accuracy,
          );
          _lastPositionRecordedAt = position.timestamp.toUtc();
          unawaited(_sendDueLocations());
        },
        onError: (error) => _setAllActiveErrors(error.toString()),
      );
      if (!started) {
        _setAllActiveErrors(
          'Разрешите приложению доступ к геопозиции в фоновом режиме.',
        );
        return;
      }

      for (final target in _targets.values) {
        final precision = target.order.locationPrecisionAt(target.config);
        _setStatus(
          target.order.id,
          OrderLocationSharingStatus(
            party: target.party,
            enabled: true,
            active: true,
            working: false,
            precision: precision,
            message: _statusMessage(
              target.order,
              target.party,
              true,
              precision,
            ),
          ),
        );
      }

      _pulseTimer ??= Timer.periodic(
        const Duration(seconds: 5),
        (_) => unawaited(_pulse()),
      );
      if (_lastPosition == null || forceImmediate) {
        final point = await service.current(background: true);
        if (point != null) {
          _lastPosition = point;
          _lastPositionRecordedAt = DateTime.now().toUtc();
        }
      }
      await _sendDueLocations(force: forceImmediate);
    } finally {
      _trackingUpdateInProgress = false;
    }
  }

  Future<void> _pulse() async {
    await _refreshTargetOrdersIfDue();
    await _ensureTracking();
    await _sendDueLocations();
  }

  Future<void> _refreshTargetOrdersIfDue() async {
    if (_orderRefreshInProgress ||
        (_targets.isEmpty && _trackTargets.isEmpty)) {
      return;
    }
    final now = DateTime.now();
    final lastRefresh = _lastOrderRefreshAt;
    if (lastRefresh != null &&
        now.difference(lastRefresh) < const Duration(seconds: 30)) {
      return;
    }
    _orderRefreshInProgress = true;
    _lastOrderRefreshAt = now;
    try {
      final repository = ref.read(ordersRepositoryProvider);
      final orderIds =
          <int>{
            for (final target in _targets.values) target.order.id,
            ..._trackTargets.keys,
          }.toList();
      for (final orderId in orderIds) {
        try {
          await synchronizeOrder(await repository.detail(orderId));
        } catch (_) {
          // A temporary HTTP failure must not stop direct XMPP delivery. The
          // next control refresh retries and CLOSED room cleanup also prevents
          // further delivery after the server reaches the terminal state.
        }
      }
    } finally {
      _orderRefreshInProgress = false;
    }
  }

  Future<void> _sendDueLocations({bool force = false}) async {
    final source = _lastPosition;
    if (source == null || (_targets.isEmpty && _trackTargets.isEmpty)) {
      return;
    }
    final now = DateTime.now();
    final sourceRecordedAt = _lastPositionRecordedAt ?? now.toUtc();
    final messaging = ref.read(messagingControllerProvider.notifier);

    for (final target in _trackTargets.values.toList()) {
      final precision = target.order.locationPrecisionAt(
        target.config,
        now: now,
      );
      if (precision != OrderLocationPrecision.precise) continue;
      unawaited(
        ref
            .read(providerTrackRecorderProvider)
            .record(
              order: target.order,
              point: source,
              recordedAt: sourceRecordedAt,
              config: target.config.track,
              namespace: target.trackNamespace,
            )
            .catchError((_) {}),
      );
    }

    for (final entry in _targets.entries.toList()) {
      final key = entry.key;
      final target = entry.value;
      final precision = target.order.locationPrecisionAt(
        target.config,
        now: now,
      );
      final intervalSeconds =
          precision == OrderLocationPrecision.precise
              ? target.config.preciseIntervalSeconds
              : target.config.preStartIntervalSeconds;
      final lastSent = _lastSentAt[key];
      if (!force &&
          lastSent != null &&
          now.difference(lastSent).inSeconds < intervalSeconds) {
        continue;
      }

      final point =
          precision == OrderLocationPrecision.approximate
              ? _approximatePoint(
                source,
                target.config.approximateRadiusMeters.toDouble(),
              )
              : source;
      final ttlSeconds = math.max(60, intervalSeconds * 3 + 30);
      final payload = <String, dynamic>{
        'schema': 1,
        'event': 'order.location.update',
        'event_id': const Uuid().v4(),
        'order_id': target.order.id,
        if (target.order.ticketId > 0) 'ticket_id': target.order.ticketId,
        'status': target.order.statusCode,
        'sender_user_id': target.userId,
        'sender_uid': target.uid,
        'sender_role': target.party.code,
        'precision': precision.code,
        'latitude': point.latitude,
        'longitude': point.longitude,
        if (precision == OrderLocationPrecision.precise &&
            source.accuracy != null)
          'accuracy_meters': source.accuracy,
        if (precision == OrderLocationPrecision.approximate)
          'radius_meters': target.config.approximateRadiusMeters,
        'recorded_at': sourceRecordedAt.toUtc().toIso8601String(),
        'expires_at':
            now.add(Duration(seconds: ttlSeconds)).toUtc().toIso8601String(),
        'store': false,
      };
      try {
        await messaging.connect();
        await messaging.join(target.roomJid);
        await messaging.sendGroup(target.roomJid, jsonEncode(payload));
        _lastSentAt[key] = now;
        _setStatus(
          target.order.id,
          OrderLocationSharingStatus(
            party: target.party,
            enabled: true,
            active: true,
            working: false,
            precision: precision,
            message: _statusMessage(
              target.order,
              target.party,
              true,
              precision,
            ),
          ),
        );
      } catch (error) {
        _setStatus(
          target.order.id,
          OrderLocationSharingStatus(
            party: target.party,
            enabled: true,
            active: false,
            working: false,
            precision: precision,
            message: 'Не удалось отправить геопозицию: $error',
          ),
        );
      }
    }
  }

  Future<void> _deactivate(
    String key, {
    required bool notify,
    required bool removeStatus,
  }) async {
    final target = _targets.remove(key);
    _lastSentAt.remove(key);
    if (target != null && notify) {
      final now = DateTime.now();
      final payload = {
        'schema': 1,
        'event': 'order.location.sharing',
        'event_id': const Uuid().v4(),
        'order_id': target.order.id,
        if (target.order.ticketId > 0) 'ticket_id': target.order.ticketId,
        'status': target.order.statusCode,
        'sender_user_id': target.userId,
        'sender_uid': target.uid,
        'sender_role': target.party.code,
        'enabled': false,
        'recorded_at': now.toUtc().toIso8601String(),
      };
      try {
        final messaging = ref.read(messagingControllerProvider.notifier);
        await messaging.connect();
        await messaging.join(target.roomJid);
        await messaging.sendGroup(target.roomJid, jsonEncode(payload));
      } catch (_) {
        // The local switch must stop tracking even if the final XMPP event
        // cannot be delivered. Remote clients also remove stale markers by TTL.
      }
    }
    if (target != null && removeStatus) {
      state = state.withoutStatus(target.order.id, target.party);
    }
  }

  void _setAllActiveErrors(String message) {
    for (final target in _targets.values) {
      _setStatus(
        target.order.id,
        OrderLocationSharingStatus(
          party: target.party,
          enabled: true,
          active: false,
          working: false,
          precision: target.order.locationPrecisionAt(target.config),
          message: message,
        ),
      );
    }
  }

  void _setStatus(int orderId, OrderLocationSharingStatus status) {
    state = state.withStatus(orderId, status);
  }

  OrderLocationParty? _currentParty(OrderModel order) {
    final session = ref.read(sessionControllerProvider).value;
    final user = session?.bootstrap?.user;
    if (user == null) return null;
    return order.locationPartyForUser(user.id, user.username);
  }

  _OrderLocationRuntimeContext _runtimeContext() {
    final session = ref.read(sessionControllerProvider).value;
    final manifest = session?.manifest;
    final user = session?.bootstrap?.user;
    final xmpp = ref.read(runtimeXmppConfigProvider);
    final profile = ref.read(buildProfileProvider);
    final config =
        manifest?.orderLocation ??
        const MobileOrderLocationConfig(
          enabled: false,
          roomType: 'order_location',
          approximateRadiusMeters: 1000,
          preStartIntervalSeconds: 300,
          preciseBeforeStartSeconds: 900,
          preciseIntervalSeconds: 10,
          distanceFilterMeters: 15,
          track: MobileOrderLocationTrackConfig(
            enabled: false,
            uploadIntervalSeconds: 300,
            minPointIntervalSeconds: 10,
            maxFileSizeMb: 10,
            endpointTemplate:
                '/dbsynce/api/v1/mobile/orders/{order_id}/provider-track/',
          ),
        );
    final collectionAvailable =
        user != null &&
        config.enabled &&
        manifest?.features['background_location'] == true &&
        profile.features.backgroundLocation;
    final trackAvailable =
        collectionAvailable &&
        config.track.enabled &&
        manifest?.features['order_location_track'] == true;
    final available =
        collectionAvailable &&
        manifest?.features['order_location'] == true &&
        xmpp.enabled;
    String reason = '';
    if (user == null) {
      reason = 'Пользователь не авторизован.';
    } else if (!config.enabled ||
        manifest?.features['order_location'] != true) {
      reason = 'Передача геопозиции отключена на этом Сервисе.';
    } else if (!profile.features.backgroundLocation ||
        manifest?.features['background_location'] != true) {
      reason = 'Сборка не поддерживает фоновую геопозицию.';
    } else if (!xmpp.enabled) {
      reason = 'XMPP для этого Сервиса недоступен.';
    }
    return _OrderLocationRuntimeContext(
      available: available,
      trackAvailable: trackAvailable,
      reason: reason,
      config: config,
      xmpp: xmpp,
      serviceCode: manifest?.serviceCode ?? 'open',
      userId: user?.id ?? 0,
      uid: user?.username ?? '',
    );
  }

  String _roomJid(int orderId, _OrderLocationRuntimeContext context) {
    return OrderRoomConvention(
      context.xmpp,
    ).roomJid(orderId, context.config.roomType);
  }

  String _trackNamespace(_OrderLocationRuntimeContext context) =>
      '${context.serviceCode}:${context.userId}';

  String _preferenceStorageKey(
    _OrderLocationRuntimeContext context,
    int orderId,
    OrderLocationParty party,
  ) =>
      'order-location-share:${context.serviceCode}:${context.userId}:$orderId:${party.code}';
}

final orderLocationSharingControllerProvider =
    NotifierProvider<OrderLocationSharingController, OrderLocationSharingState>(
      OrderLocationSharingController.new,
    );

class _ShareTarget {
  const _ShareTarget({
    required this.order,
    required this.party,
    required this.config,
    required this.roomJid,
    required this.userId,
    required this.uid,
  });

  final OrderModel order;
  final OrderLocationParty party;
  final MobileOrderLocationConfig config;
  final String roomJid;
  final int userId;
  final String uid;
}

class _TrackTarget {
  const _TrackTarget({
    required this.order,
    required this.config,
    required this.trackNamespace,
  });

  final OrderModel order;
  final MobileOrderLocationConfig config;
  final String trackNamespace;
}

class _OrderLocationRuntimeContext {
  const _OrderLocationRuntimeContext({
    required this.available,
    required this.trackAvailable,
    required this.reason,
    required this.config,
    required this.xmpp,
    required this.serviceCode,
    required this.userId,
    required this.uid,
  });

  final bool available;
  final bool trackAvailable;
  final String reason;
  final MobileOrderLocationConfig config;
  final RuntimeXmppConfig xmpp;
  final String serviceCode;
  final int userId;
  final String uid;
}

String _targetKey(int orderId, OrderLocationParty party) =>
    '$orderId:${party.code}';

GeoPoint _approximatePoint(GeoPoint source, double radiusMeters) {
  const metersPerDegree = 111320.0;
  final latitudeStep = radiusMeters / metersPerDegree;
  final cosine = math.cos(source.latitude * math.pi / 180).abs();
  final longitudeStep =
      radiusMeters / (metersPerDegree * math.max(cosine, 0.1));
  double center(double value, double step) =>
      ((value / step).floorToDouble() + 0.5) * step;
  return GeoPoint(
    latitude: center(source.latitude, latitudeStep),
    longitude: center(source.longitude, longitudeStep),
    accuracy: radiusMeters,
  );
}

String _statusMessage(
  OrderModel order,
  OrderLocationParty party,
  bool enabled,
  OrderLocationPrecision precision,
) {
  if (!enabled) return 'Передача геопозиции выключена.';
  final recipient =
      party == OrderLocationParty.provider
          ? (order.hasDistinctReceiver ? 'клиенту и получателю' : 'клиенту')
          : 'исполнителю';
  return '${precision.title} передаётся $recipient.';
}
