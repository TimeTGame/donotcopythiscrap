import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geolocator_android/geolocator_android.dart';
import 'package:geolocator_apple/geolocator_apple.dart';
import 'package:sharix_mobile/src/config/build_profile.dart';
import 'package:sharix_mobile/src/orders/models/order_models.dart';

class LocationService {
  LocationService(this.profile);

  final BuildProfile profile;
  StreamSubscription<Position>? _subscription;
  int? _intervalSeconds;
  int? _distanceFilterMeters;

  bool get tracking => _subscription != null;
  int? get intervalSeconds => _intervalSeconds;
  int? get distanceFilterMeters => _distanceFilterMeters;

  Future<bool> ensurePermission({bool background = false}) async {
    if (!await Geolocator.isLocationServiceEnabled()) return false;
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      return false;
    }
    if (background && permission != LocationPermission.always) {
      permission = await Geolocator.requestPermission();
    }
    return background
        ? permission == LocationPermission.always
        : permission == LocationPermission.always ||
            permission == LocationPermission.whileInUse;
  }

  Future<GeoPoint?> current({bool background = false}) async {
    if (!await ensurePermission(background: background)) return null;
    final position = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
    );
    return GeoPoint(
      latitude: position.latitude,
      longitude: position.longitude,
      accuracy: position.accuracy,
    );
  }

  Future<bool> startTracking({
    required int intervalSeconds,
    required int distanceFilterMeters,
    required void Function(Position position) onPosition,
    void Function(Object error)? onError,
  }) async {
    if (!profile.features.backgroundLocation ||
        !await ensurePermission(background: true)) {
      return false;
    }

    final normalizedInterval = intervalSeconds.clamp(5, 86400).toInt();
    final normalizedDistance = distanceFilterMeters.clamp(0, 10000).toInt();
    if (_subscription != null &&
        _intervalSeconds == normalizedInterval &&
        _distanceFilterMeters == normalizedDistance) {
      return true;
    }

    await stopTracking();
    final LocationSettings settings;
    if (defaultTargetPlatform == TargetPlatform.android) {
      settings = AndroidSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: normalizedDistance,
        intervalDuration: Duration(seconds: normalizedInterval),
        foregroundNotificationConfig: ForegroundNotificationConfig(
          notificationTitle: profile.location.foregroundNotificationTitle,
          notificationText: profile.location.foregroundNotificationText,
          enableWakeLock: true,
          setOngoing: true,
        ),
      );
    } else if (defaultTargetPlatform == TargetPlatform.iOS) {
      settings = AppleSettings(
        accuracy: LocationAccuracy.bestForNavigation,
        activityType: ActivityType.automotiveNavigation,
        distanceFilter: normalizedDistance,
        pauseLocationUpdatesAutomatically: false,
        showBackgroundLocationIndicator: true,
        allowBackgroundLocationUpdates: true,
      );
    } else {
      settings = LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: normalizedDistance,
      );
    }

    _intervalSeconds = normalizedInterval;
    _distanceFilterMeters = normalizedDistance;
    _subscription = Geolocator.getPositionStream(
      locationSettings: settings,
    ).listen(onPosition, onError: onError);
    return true;
  }

  Future<void> stopTracking() async {
    await _subscription?.cancel();
    _subscription = null;
    _intervalSeconds = null;
    _distanceFilterMeters = null;
  }
}
