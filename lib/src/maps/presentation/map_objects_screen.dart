import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:sharix_mobile/generated/l10n/app_localizations.dart';
import 'package:sharix_mobile/src/core/presentation/async_widgets.dart';
import 'package:sharix_mobile/src/core/presentation/terminology.dart';
import 'package:sharix_mobile/src/auth/data/session_controller.dart';
import 'package:sharix_mobile/src/core/providers/core_providers.dart';
import 'package:sharix_mobile/src/maps/data/runtime_map_config.dart';
import 'package:sharix_mobile/src/maps/data/map_models.dart';
import 'package:sharix_mobile/src/maps/presentation/map_providers.dart';

class MapObjectsScreen extends ConsumerWidget {
  const MapObjectsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(buildProfileProvider);
    final manifest = ref.watch(sessionControllerProvider).value?.manifest;
    final l10n = AppLocalizations.of(context);
    final serviceOffers = mobileTerm(manifest, l10n, 'service_offer', 'plural');
    final resources = mobileTerm(manifest, l10n, 'resource', 'plural');
    final mapConfig = RuntimeMapConfig.resolve(
      profile: profile,
      manifest: manifest,
    );
    final async = ref.watch(mobileMapProvider);
    return async.when(
      loading: () => const LoadingPane(),
      error:
          (error, stack) => ErrorPane(
            error: error,
            onRetry: () => ref.invalidate(mobileMapProvider),
          ),
      data: (payload) {
        if (payload.groups.isEmpty) {
          return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(mobileMapProvider);
              await ref.read(mobileMapProvider.future);
            },
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(24),
              children: const [
                SizedBox(height: 160),
                Icon(Icons.map_outlined, size: 64),
                SizedBox(height: 16),
                Text(
                  'На карте пока нет предложений или ресурсов с координатами.',
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          );
        }
        final first = payload.groups.first.location;
        return Stack(
          children: [
            FlutterMap(
              options: MapOptions(
                initialCenter: LatLng(first.latitude, first.longitude),
                initialZoom: mapConfig.initialZoom,
              ),
              children: [
                TileLayer(
                  urlTemplate: mapConfig.tileUrl,
                  userAgentPackageName: profile.identity.androidApplicationId,
                ),
                MarkerLayer(
                  markers: [
                    for (final group in payload.groups)
                      Marker(
                        point: LatLng(
                          group.location.latitude,
                          group.location.longitude,
                        ),
                        width: 58,
                        height: 58,
                        child: _MapMarker(
                          group: group,
                          onTap: () {
                            if (group.objects.length == 1) {
                              context.push(
                                '/map/object',
                                extra: group.objects.first,
                              );
                            } else {
                              context.push('/map/group', extra: group);
                            }
                          },
                        ),
                      ),
                  ],
                ),
                Align(
                  alignment: Alignment.bottomRight,
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: Theme.of(
                          context,
                        ).colorScheme.surface.withValues(alpha: 0.92),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(6),
                        child: Text(
                          mapConfig.attribution,
                          style: Theme.of(context).textTheme.labelSmall,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            Positioned(
              left: 12,
              top: 12,
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.location_on_outlined, size: 18),
                      const SizedBox(width: 4),
                      Text(serviceOffers),
                      const SizedBox(width: 12),
                      const Icon(Icons.inventory_2_outlined, size: 18),
                      const SizedBox(width: 4),
                      Text(resources),
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              right: 12,
              top: 12,
              child: FloatingActionButton.small(
                heroTag: 'map-refresh',
                onPressed: () => ref.invalidate(mobileMapProvider),
                child: const Icon(Icons.refresh),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _MapMarker extends StatelessWidget {
  const _MapMarker({required this.group, required this.onTap});

  final MapObjectGroup group;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final icon =
        group.onlyResources
            ? Icons.inventory_2
            : group.onlyOffers
            ? Icons.location_on
            : Icons.layers;
    final color =
        group.onlyResources
            ? colorScheme.tertiaryContainer
            : group.onlyOffers
            ? colorScheme.primaryContainer
            : colorScheme.secondaryContainer;
    return GestureDetector(
      onTap: onTap,
      child: Stack(
        alignment: Alignment.center,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              border: Border.all(color: colorScheme.outline, width: 1.5),
              boxShadow: const [
                BoxShadow(blurRadius: 5, color: Colors.black26),
              ],
            ),
            child: SizedBox.square(dimension: 48, child: Icon(icon, size: 29)),
          ),
          if (group.objects.length > 1)
            Positioned(
              right: 0,
              top: 0,
              child: Badge(label: Text('${group.objects.length}')),
            ),
        ],
      ),
    );
  }
}
