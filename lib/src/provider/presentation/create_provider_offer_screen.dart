import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sharix_mobile/src/core/providers/core_providers.dart';
import 'package:sharix_mobile/src/location/models/address_models.dart';
import 'package:sharix_mobile/src/location/presentation/address_point_picker.dart';
import 'package:sharix_mobile/src/provider/data/provider_models.dart';
import 'package:sharix_mobile/src/provider/presentation/provider_providers.dart';

class CreateProviderOfferScreen extends ConsumerStatefulWidget {
  const CreateProviderOfferScreen({
    super.key,
    this.initialCompanyId,
    this.initialCategoryId,
    this.initialServiceId,
    this.initialResourceId,
    this.initialAddress = '',
    this.initialLocation,
  });

  final int? initialCompanyId;
  final int? initialCategoryId;
  final int? initialServiceId;
  final int? initialResourceId;
  final String initialAddress;
  final AddressPoint? initialLocation;

  @override
  ConsumerState<CreateProviderOfferScreen> createState() =>
      _CreateProviderOfferScreenState();
}

class _CreateProviderOfferScreenState
    extends ConsumerState<CreateProviderOfferScreen> {
  final _form = GlobalKey<FormState>();
  final _gap = TextEditingController(text: '0');
  final _start = TextEditingController();
  final _finish = TextEditingController();

  ProviderOfferOptions? _options;
  int? _companyId;
  int? _categoryId;
  int? _serviceId;
  int? _resourceId;
  String _locationType = '0';
  bool _finishSame = true;
  bool _loading = true;
  bool _saving = false;
  String? _error;
  AddressPoint? _startPoint;
  AddressPoint? _finishPoint;

  @override
  void initState() {
    super.initState();
    _companyId = widget.initialCompanyId;
    _categoryId = widget.initialCategoryId;
    _serviceId = widget.initialServiceId;
    _resourceId = widget.initialResourceId;
    _start.text = widget.initialAddress;
    _startPoint = widget.initialLocation;
    Future.microtask(_loadOptions);
  }

  @override
  void dispose() {
    _gap.dispose();
    _start.dispose();
    _finish.dispose();
    super.dispose();
  }

  Future<void> _loadOptions() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final options = await ref
          .read(providerRepositoryProvider)
          .offerOptions(
            companyId: _companyId,
            categoryId: _categoryId,
            serviceId: _serviceId,
            resourceId: _resourceId,
          );
      if (!mounted) return;
      setState(() {
        _options = options;
        if (!options.companies.any((item) => item.id == _companyId)) {
          _companyId =
              options.companies.length == 1 ? options.companies.first.id : null;
        }
        if (!options.services.any((item) => item.id == _serviceId)) {
          _serviceId = null;
        }
        if (!options.resources.any((item) => item.id == _resourceId)) {
          _resourceId = null;
        }
        final selectedService = _selectedServiceFrom(options);
        if (selectedService?.locationTypeLocked == true &&
            selectedService!.locationType.isNotEmpty) {
          _locationType = selectedService.locationType;
        } else if (!options.locationTypes.any(
          (item) => item.code == _locationType,
        )) {
          _locationType =
              options.locationTypes.isEmpty
                  ? '0'
                  : options.locationTypes.first.code;
        }
      });
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  ProviderOfferOptionItem? _selectedServiceFrom(ProviderOfferOptions options) {
    for (final item in options.services) {
      if (item.id == _serviceId) return item;
    }
    return null;
  }

  ProviderOfferOptionItem? get _selectedService {
    final options = _options;
    return options == null ? null : _selectedServiceFrom(options);
  }

  bool get _locationTypeLocked => _selectedService?.locationTypeLocked == true;

  bool get _usesStart => _locationType == '0' || _locationType == '2';
  bool get _usesFinish => _locationType == '2' && !_finishSame;

  Future<void> _submit() async {
    if (!_form.currentState!.validate() || _serviceId == null) return;
    setState(() => _saving = true);
    try {
      await ref.read(providerRepositoryProvider).createOffer({
        'company_id': _companyId,
        'service_id': _serviceId,
        'resource_id': _resourceId,
        'gap': int.tryParse(_gap.text.trim()) ?? 0,
        'location_type': _locationType,
        'default_address': _usesStart ? _start.text.trim() : '',
        'default_location': _usesStart ? _startPoint?.toJson() : null,
        'finish_same_as_start': _finishSame,
        'default_address_finish': _usesFinish ? _finish.text.trim() : '',
        'default_location_finish': _usesFinish ? _finishPoint?.toJson() : null,
      });
      ref.invalidate(providerOffersProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Предложение создано и отправлено на активацию.'),
        ),
      );
      context.go('/provider');
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.toString())));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final options = _options;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (_loading) const LinearProgressIndicator(),
        if (_error != null) ...[
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(_error!),
            ),
          ),
          const SizedBox(height: 12),
        ],
        if (options != null && !options.available)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(options.reason),
            ),
          )
        else if (options != null)
          Form(
            key: _form,
            child: Column(
              children: [
                DropdownButtonFormField<int>(
                  key: ValueKey('offer-company-$_companyId'),
                  initialValue: _companyId,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Компания'),
                  items: [
                    for (final item in options.companies)
                      DropdownMenuItem(
                        value: item.id,
                        child: Text(
                          item.title,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged:
                      _loading
                          ? null
                          : (value) {
                            setState(() {
                              _companyId = value;
                              _serviceId = null;
                              _resourceId = null;
                            });
                            _loadOptions();
                          },
                  validator:
                      (value) => value == null ? 'Выберите компанию' : null,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<int>(
                  key: ValueKey('offer-service-$_serviceId'),
                  initialValue: _serviceId,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Тариф'),
                  items: [
                    for (final item in options.services)
                      DropdownMenuItem(
                        value: item.id,
                        child: Text(
                          item.title,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged:
                      _loading
                          ? null
                          : (value) {
                            setState(() {
                              _serviceId = value;
                              _resourceId = null;
                            });
                            _loadOptions();
                          },
                  validator: (value) => value == null ? 'Выберите тариф' : null,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<int?>(
                  key: ValueKey('offer-resource-$_resourceId'),
                  initialValue: _resourceId,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Ресурс'),
                  items: [
                    const DropdownMenuItem<int?>(
                      value: null,
                      child: Text('Без ресурса'),
                    ),
                    for (final item in options.resources)
                      DropdownMenuItem<int?>(
                        value: item.id,
                        child: Text(
                          item.title,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged:
                      _loading
                          ? null
                          : (value) {
                            setState(() => _resourceId = value);
                            _loadOptions();
                          },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _gap,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Gap, минут'),
                  validator: (value) {
                    final gap = int.tryParse(value?.trim() ?? '');
                    if (gap == null || gap < 0) {
                      return 'Укажите неотрицательное целое число';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  key: ValueKey(
                    'offer-location-${_serviceId ?? 0}-$_locationType',
                  ),
                  initialValue: _locationType,
                  decoration: InputDecoration(
                    labelText: 'Тип геолокации',
                    helperText:
                        _locationTypeLocked
                            ? 'Определяется выбранным Тарифом'
                            : 'Выберите для создаваемого Предложения',
                  ),
                  items: [
                    for (final item in options.locationTypes)
                      DropdownMenuItem(
                        value: item.code,
                        child: Text(item.title),
                      ),
                  ],
                  onChanged:
                      _locationTypeLocked
                          ? null
                          : (value) {
                            if (value != null) {
                              setState(() => _locationType = value);
                            }
                          },
                ),
                if (_usesStart) ...[
                  const SizedBox(height: 12),
                  AddressPointFormField(
                    controller: _start,
                    label: 'Точка предложения',
                    prefixIcon: Icons.place_outlined,
                    selection: _startPoint,
                    isRequired: true,
                    onChanged: (_) {
                      if (_startPoint != null)
                        setState(() => _startPoint = null);
                    },
                    onSelected: (selection) {
                      setState(() {
                        _start.text =
                            selection.label.isEmpty
                                ? selection.point.coordinates
                                : selection.label;
                        _startPoint = selection.point;
                      });
                    },
                  ),
                ],
                if (_locationType == '2') ...[
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    value: _finishSame,
                    title: const Text('Точка завершения совпадает с начальной'),
                    onChanged:
                        (value) => setState(() => _finishSame = value ?? true),
                  ),
                  if (_usesFinish)
                    AddressPointFormField(
                      controller: _finish,
                      label: 'Точка завершения',
                      prefixIcon: Icons.flag_outlined,
                      selection: _finishPoint,
                      isRequired: true,
                      onChanged: (_) {
                        if (_finishPoint != null) {
                          setState(() => _finishPoint = null);
                        }
                      },
                      onSelected: (selection) {
                        setState(() {
                          _finish.text =
                              selection.label.isEmpty
                                  ? selection.point.coordinates
                                  : selection.label;
                          _finishPoint = selection.point;
                        });
                      },
                    ),
                ],
                const SizedBox(height: 20),
                FilledButton(
                  onPressed: _saving || _loading ? null : _submit,
                  child: const Text('Отправить на активацию'),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
