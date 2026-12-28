import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:sharix_mobile/src/core/providers/core_providers.dart';
import 'package:sharix_mobile/src/core/runtime/runtime_config_controller.dart';
import 'package:sharix_mobile/src/location/data/location_providers.dart';
import 'package:sharix_mobile/src/location/models/address_models.dart';

Future<AddressSelection?> showAddressPointPicker(
  BuildContext context, {
  required String title,
  String initialAddress = '',
  AddressPoint? initialPoint,
}) {
  return Navigator.of(context).push<AddressSelection>(
    MaterialPageRoute(
      fullscreenDialog: true,
      builder:
          (_) => AddressPointPickerScreen(
            title: title,
            initialAddress: initialAddress,
            initialPoint: initialPoint,
          ),
    ),
  );
}

class AddressPointFormField extends StatelessWidget {
  const AddressPointFormField({
    super.key,
    required this.controller,
    required this.label,
    required this.prefixIcon,
    required this.onSelected,
    this.selection,
    this.onChanged,
    this.isRequired = false,
  });

  final TextEditingController controller;
  final String label;
  final IconData prefixIcon;
  final AddressPoint? selection;
  final ValueChanged<AddressSelection> onSelected;
  final ValueChanged<String>? onChanged;
  final bool isRequired;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      onChanged: onChanged,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(prefixIcon),
        helperText:
            selection == null
                ? 'Введите адрес или выберите точку на карте'
                : selection!.coordinates,
        suffixIcon: IconButton(
          tooltip: 'Выбрать адрес и точку на карте',
          icon: Icon(
            selection == null ? Icons.map_outlined : Icons.location_on,
          ),
          onPressed: () async {
            final result = await showAddressPointPicker(
              context,
              title: label,
              initialAddress: controller.text.trim(),
              initialPoint: selection,
            );
            if (result != null) onSelected(result);
          },
        ),
      ),
      validator:
          isRequired
              ? (value) =>
                  value == null || value.trim().isEmpty ? 'Укажите место' : null
              : null,
    );
  }
}

class AddressPointPickerScreen extends ConsumerStatefulWidget {
  const AddressPointPickerScreen({
    super.key,
    required this.title,
    required this.initialAddress,
    required this.initialPoint,
  });

  final String title;
  final String initialAddress;
  final AddressPoint? initialPoint;

  @override
  ConsumerState<AddressPointPickerScreen> createState() =>
      _AddressPointPickerScreenState();
}

class _AddressPointPickerScreenState
    extends ConsumerState<AddressPointPickerScreen> {
  final _searchController = TextEditingController();
  final _mapController = MapController();
  List<AddressSelection> _results = const [];
  AddressSelection? _selection;
  bool _searching = false;
  bool _resolving = false;

  @override
  void initState() {
    super.initState();
    _searchController.text = widget.initialAddress;
    if (widget.initialPoint != null) {
      _selection = AddressSelection(
        label: widget.initialAddress,
        point: widget.initialPoint!,
      );
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _mapController.dispose();
    super.dispose();
  }

  Future<void> _search() async {
    final query = _searchController.text.trim();
    if (query.length < 3) {
      _showMessage('Введите не менее трёх символов');
      return;
    }
    setState(() {
      _searching = true;
      _results = const [];
    });
    try {
      final results = await ref.read(geocodingRepositoryProvider).search(query);
      if (!mounted) return;
      setState(() => _results = results);
      if (results.isEmpty) _showMessage('Подходящие адреса не найдены');
    } catch (error) {
      if (mounted) _showMessage(error.toString());
    } finally {
      if (mounted) setState(() => _searching = false);
    }
  }

  void _selectResult(AddressSelection result) {
    setState(() {
      _selection = result;
      _results = const [];
      _searchController.text = result.label;
    });
    _mapController.move(
      LatLng(result.point.latitude, result.point.longitude),
      16,
    );
  }

  Future<void> _selectPoint(AddressPoint point) async {
    setState(() {
      _selection = AddressSelection(label: point.coordinates, point: point);
      _resolving = true;
    });
    try {
      final result = await ref.read(geocodingRepositoryProvider).reverse(point);
      if (!mounted) return;
      setState(() {
        _selection = result;
        _searchController.text =
            result.label.isEmpty ? result.point.coordinates : result.label;
      });
    } catch (error) {
      if (mounted) _showMessage(error.toString());
    } finally {
      if (mounted) setState(() => _resolving = false);
    }
  }

  Future<void> _useCurrentLocation() async {
    try {
      final current = await ref.read(locationServiceProvider).current();
      if (current == null) {
        throw StateError('Не удалось получить текущую геопозицию');
      }
      final point = AddressPoint(
        latitude: current.latitude,
        longitude: current.longitude,
      );
      _mapController.move(LatLng(point.latitude, point.longitude), 16);
      await _selectPoint(point);
    } catch (error) {
      if (mounted) _showMessage(error.toString());
    }
  }

  void _showMessage(String value) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(value)));
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(buildProfileProvider);
    final runtime = ref.watch(runtimeConfigControllerProvider).asData?.value;
    final maps = runtime?.manifest?.maps ?? const <String, dynamic>{};
    final initialPoint = _selection?.point;
    final center =
        initialPoint == null
            ? LatLng(
              _double(maps['initial_latitude'], profile.maps.initialLatitude),
              _double(maps['initial_longitude'], profile.maps.initialLongitude),
            )
            : LatLng(initialPoint.latitude, initialPoint.longitude);
    final initialZoom = _double(maps['initial_zoom'], profile.maps.initialZoom);
    final tileUrl = _string(maps['tile_url'], profile.maps.tileUrl);
    final attribution = _string(maps['attribution'], profile.maps.attribution);

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
        actions: [
          IconButton(
            tooltip: 'Текущая геопозиция',
            onPressed: _resolving ? null : _useCurrentLocation,
            icon: const Icon(Icons.my_location),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _searchController,
                      textInputAction: TextInputAction.search,
                      onSubmitted: (_) => _search(),
                      decoration: const InputDecoration(
                        labelText: 'Поиск адреса',
                        prefixIcon: Icon(Icons.search),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: _searching ? null : _search,
                    child: const Text('Найти'),
                  ),
                ],
              ),
            ),
            if (_searching) const LinearProgressIndicator(),
            if (_results.isNotEmpty)
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 190),
                child: Material(
                  elevation: 2,
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: _results.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final result = _results[index];
                      return ListTile(
                        leading: const Icon(Icons.place_outlined),
                        title: Text(result.label),
                        subtitle: Text(result.point.coordinates),
                        onTap: () => _selectResult(result),
                      );
                    },
                  ),
                ),
              ),
            Expanded(
              child: Stack(
                children: [
                  FlutterMap(
                    mapController: _mapController,
                    options: MapOptions(
                      initialCenter: center,
                      initialZoom: initialZoom,
                      onTap:
                          (_, latLng) => _selectPoint(
                            AddressPoint(
                              latitude: latLng.latitude,
                              longitude: latLng.longitude,
                            ),
                          ),
                    ),
                    children: [
                      TileLayer(
                        urlTemplate: tileUrl,
                        userAgentPackageName:
                            profile.identity.androidApplicationId,
                      ),
                      if (_selection != null)
                        MarkerLayer(
                          markers: [
                            Marker(
                              point: LatLng(
                                _selection!.point.latitude,
                                _selection!.point.longitude,
                              ),
                              width: 54,
                              height: 54,
                              child: Icon(
                                Icons.location_on,
                                size: 46,
                                color: Theme.of(context).colorScheme.primary,
                              ),
                            ),
                          ],
                        ),
                      Align(
                        alignment: Alignment.bottomRight,
                        child: Container(
                          margin: const EdgeInsets.all(8),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Theme.of(
                              context,
                            ).colorScheme.surface.withValues(alpha: 0.9),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            attribution,
                            style: Theme.of(context).textTheme.labelSmall,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (_resolving)
                    const Align(
                      alignment: Alignment.topCenter,
                      child: LinearProgressIndicator(),
                    ),
                ],
              ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        _selection?.label.isNotEmpty == true
                            ? _selection!.label
                            : 'Нажмите на карту или найдите адрес',
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 12),
                    FilledButton.icon(
                      onPressed:
                          _selection == null || _resolving
                              ? null
                              : () => Navigator.of(context).pop(_selection),
                      icon: const Icon(Icons.check),
                      label: const Text('Выбрать'),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

double _double(Object? value, double fallback) =>
    double.tryParse(value?.toString() ?? '') ?? fallback;

String _string(Object? value, String fallback) {
  final result = value?.toString().trim() ?? '';
  return result.isEmpty ? fallback : result;
}
