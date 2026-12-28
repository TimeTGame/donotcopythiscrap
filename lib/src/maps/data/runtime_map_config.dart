import 'package:sharix_mobile/src/config/build_profile.dart';
import 'package:sharix_mobile/src/core/models/mobile_models.dart';
import 'package:sharix_mobile/src/core/utils/json.dart';

class RuntimeMapConfig {
  const RuntimeMapConfig({
    required this.tileUrl,
    required this.attribution,
    required this.initialLatitude,
    required this.initialLongitude,
    required this.initialZoom,
  });

  factory RuntimeMapConfig.resolve({
    required BuildProfile profile,
    MobileManifest? manifest,
  }) {
    final maps = manifest?.maps ?? const <String, dynamic>{};
    return RuntimeMapConfig(
      tileUrl: jsonString(maps['tile_url'], profile.maps.tileUrl),
      attribution: jsonString(maps['attribution'], profile.maps.attribution),
      initialLatitude: _double(
        maps['initial_latitude'],
        profile.maps.initialLatitude,
      ),
      initialLongitude: _double(
        maps['initial_longitude'],
        profile.maps.initialLongitude,
      ),
      initialZoom: _double(maps['initial_zoom'], profile.maps.initialZoom),
    );
  }

  final String tileUrl;
  final String attribution;
  final double initialLatitude;
  final double initialLongitude;
  final double initialZoom;
}

double _double(Object? value, double fallback) =>
    value is num ? value.toDouble() : double.tryParse('$value') ?? fallback;
