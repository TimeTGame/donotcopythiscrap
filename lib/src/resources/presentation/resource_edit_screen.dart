import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sharix_mobile/src/core/providers/core_providers.dart';
import 'package:sharix_mobile/src/core/utils/json.dart';
import 'package:sharix_mobile/src/location/models/address_models.dart';
import 'package:sharix_mobile/src/location/presentation/address_point_picker.dart';
import 'package:sharix_mobile/src/resources/models/resource_models.dart';
import 'package:sharix_mobile/src/resources/presentation/resource_providers.dart';

class ResourceEditScreen extends ConsumerStatefulWidget {
  const ResourceEditScreen({super.key, this.resourceId});

  final int? resourceId;

  @override
  ConsumerState<ResourceEditScreen> createState() => _ResourceEditScreenState();
}

class _ResourceEditScreenState extends ConsumerState<ResourceEditScreen> {
  final _formKey = GlobalKey<FormState>();
  final Map<String, TextEditingController> _controllers = {};
  final Map<String, bool> _booleans = {};
  final Map<String, String?> _choices = {};
  final Map<String, Set<String>> _multiChoices = {};

  Map<String, dynamic>? _schema;
  Map<String, dynamic>? _resource;
  String? _companyId;
  String? _resourceType;
  bool _loading = true;
  bool _loadingSchema = false;
  bool _saving = false;
  Object? _error;

  bool get _editing => widget.resourceId != null;
  String _key(String section, String field) => '$section::$field';

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final repo = ref.read(resourcesRepositoryProvider);
      if (_editing) {
        final detail = await repo.detail(widget.resourceId!);
        _resource = jsonMap(detail['resource']);
        _companyId = jsonMap(_resource!['company'])['id']?.toString();
        _resourceType = jsonString(_resource!['resource_type']);
        _schema = await repo.createSchema(resourceType: _resourceType);
        _initializeExtensionValues(
          jsonMap(jsonMap(_resource!['extension'])['values']),
        );
      } else {
        _schema = await repo.createSchema();
        final selected = jsonMap(jsonMap(_schema!['base'])['selected']);
        _companyId = selected['company_id']?.toString();
      }
    } catch (error) {
      _error = error;
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _clearExtensionState() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    _controllers.clear();
    _booleans.clear();
    _choices.clear();
    _multiChoices.clear();
  }

  void _initializeExtensionValues(Map<String, dynamic> valuesPayload) {
    final values = <String, Map<String, dynamic>>{};
    for (final item in jsonList(valuesPayload['sections'])) {
      final section = jsonMap(item);
      values[jsonString(section['code'])] = jsonMap(section['values']);
    }
    _initializeFields(values);
  }

  void _initializeFields(Map<String, Map<String, dynamic>> values) {
    final extension = jsonMap(_schema?['extension']);
    for (final sectionObject in jsonList(extension['sections'])) {
      final section = jsonMap(sectionObject);
      final sectionCode = jsonString(section['code']);
      final sectionValues = values[sectionCode] ?? const {};
      for (final fieldObject in jsonList(section['fields'])) {
        final field = jsonMap(fieldObject);
        final fieldKey = jsonString(field['key']);
        final compound = _key(sectionCode, fieldKey);
        final type = jsonString(field['type'], 'string');
        final value = sectionValues[fieldKey];
        if (type == 'boolean' || type == 'bool') {
          _booleans[compound] = value == true;
        } else if (type == 'select' || type == 'choice') {
          _choices[compound] = value?.toString();
        } else if (type == 'multi_select') {
          _multiChoices[compound] = {
            for (final item in jsonList(value)) item.toString(),
          };
        } else {
          _controllers[compound] = TextEditingController(
            text: value?.toString() ?? '',
          );
        }
      }
    }
  }

  Future<void> _changeResourceType(String? value) async {
    if (value == null || value == _resourceType) return;
    setState(() {
      _resourceType = value;
      _loadingSchema = true;
    });
    try {
      final schema = await ref
          .read(resourcesRepositoryProvider)
          .createSchema(resourceType: value);
      _clearExtensionState();
      _schema = schema;
      _initializeFields(const {});
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.toString())));
      }
    } finally {
      if (mounted) setState(() => _loadingSchema = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_error.toString()),
            const SizedBox(height: 12),
            FilledButton(onPressed: _load, child: const Text('Повторить')),
          ],
        ),
      );
    }

    final schema = _schema ?? const <String, dynamic>{};
    if (schema['available'] == false) {
      return Center(child: Text(jsonString(schema['reason'])));
    }
    final base = jsonMap(schema['base']);
    final companies = <ResourceChoice>[
      for (final item in jsonList(base['companies']))
        ResourceChoice.fromJson(item),
    ];
    if (_editing &&
        _companyId != null &&
        !companies.any((item) => item.value == _companyId)) {
      final company = jsonMap(_resource?['company']);
      companies.add(
        ResourceChoice(_companyId!, jsonString(company['title'], 'Компания')),
      );
    }
    final resourceTypes = <ResourceChoice>[
      for (final item in jsonList(base['resource_types']))
        ResourceChoice.fromJson(item),
    ];
    if (_resourceType != null &&
        !resourceTypes.any((item) => item.value == _resourceType)) {
      resourceTypes.add(
        ResourceChoice(
          _resourceType!,
          jsonString(_resource?['resource_type_title'], _resourceType!),
        ),
      );
    }
    final sections = [
      for (final item in jsonList(jsonMap(schema['extension'])['sections']))
        jsonMap(item),
    ];

    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            _editing ? 'Изменить ресурс' : 'Добавить ресурс',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            initialValue: _companyId,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Компания'),
            items: [
              for (final item in companies)
                DropdownMenuItem(
                  value: item.value,
                  child: Text(item.label, overflow: TextOverflow.ellipsis),
                ),
            ],
            onChanged: _editing ? null : (value) => _companyId = value,
            validator: (value) => value == null ? 'Выберите компанию' : null,
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: _resourceType,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Тип ресурса'),
            items: [
              for (final item in resourceTypes)
                DropdownMenuItem(
                  value: item.value,
                  child: Text(item.label, overflow: TextOverflow.ellipsis),
                ),
            ],
            onChanged: _loadingSchema ? null : _changeResourceType,
            validator: (value) => value == null ? 'Выберите тип ресурса' : null,
          ),
          if (_loadingSchema) ...[
            const SizedBox(height: 12),
            const LinearProgressIndicator(),
          ],
          for (final section in sections) ...[
            const SizedBox(height: 20),
            Text(
              firstNonEmpty([section['title'], section['code']]) ?? '',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            if (jsonString(section['description']).isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(jsonString(section['description'])),
            ],
            const SizedBox(height: 12),
            ..._buildSectionFields(section),
          ],
          const SizedBox(height: 24),
          FilledButton(
            onPressed: _saving || _loadingSchema ? null : _save,
            child: Text(_saving ? 'Сохранение…' : 'Сохранить'),
          ),
          const SizedBox(height: 8),
          const Text(
            'После сохранения ресурс будет отправлен на проверку.',
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  List<Widget> _buildSectionFields(Map<String, dynamic> section) {
    final fields = [
      for (final item in jsonList(section['fields'])) jsonMap(item),
    ];
    final keys = fields.map((field) => jsonString(field['key'])).toSet();
    final hasAddress = keys.contains('address');
    final hasCoordinates =
        keys.contains('latitude') && keys.contains('longitude');
    final widgets = <Widget>[];
    for (final field in fields) {
      final key = jsonString(field['key']);
      if (hasCoordinates && (key == 'latitude' || key == 'longitude')) continue;
      widgets.add(
        hasAddress && key == 'address'
            ? _buildAddressField(section, field)
            : _buildDynamicField(section, field),
      );
      widgets.add(const SizedBox(height: 12));
    }
    return widgets;
  }

  Widget _buildAddressField(
    Map<String, dynamic> section,
    Map<String, dynamic> field,
  ) {
    final code = jsonString(section['code']);
    final addressController = _controllers[_key(code, 'address')]!;
    final latitudeController = _controllers[_key(code, 'latitude')];
    final longitudeController = _controllers[_key(code, 'longitude')];
    final latitude = double.tryParse(latitudeController?.text ?? '');
    final longitude = double.tryParse(longitudeController?.text ?? '');
    final point =
        latitude == null || longitude == null
            ? null
            : AddressPoint(latitude: latitude, longitude: longitude);
    return AddressPointFormField(
      controller: addressController,
      label: jsonString(field['label'], 'Адрес'),
      prefixIcon: Icons.location_on_outlined,
      selection: point,
      isRequired: field['required'] == true,
      onChanged: (_) {
        latitudeController?.clear();
        longitudeController?.clear();
        setState(() {});
      },
      onSelected: (selection) {
        setState(() {
          addressController.text =
              selection.label.isEmpty
                  ? selection.point.coordinates
                  : selection.label;
          latitudeController?.text = selection.point.latitude.toString();
          longitudeController?.text = selection.point.longitude.toString();
        });
      },
    );
  }

  Widget _buildDynamicField(
    Map<String, dynamic> section,
    Map<String, dynamic> field,
  ) {
    final code = jsonString(section['code']);
    final fieldKey = jsonString(field['key']);
    final compound = _key(code, fieldKey);
    final type = jsonString(field['type'], 'string');
    final label = jsonString(field['label'], fieldKey);
    final required = field['required'] == true;
    final readOnly = field['read_only'] == true;

    if (type == 'boolean' || type == 'bool') {
      return SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(label),
        subtitle: required ? const Text('Обязательное поле') : null,
        value: _booleans[compound] ?? false,
        onChanged:
            readOnly
                ? null
                : (value) => setState(() => _booleans[compound] = value),
      );
    }
    if (type == 'select' || type == 'choice') {
      final choices = [
        for (final item in jsonList(field['choices']))
          ResourceChoice.fromJson(item),
      ];
      return DropdownButtonFormField<String>(
        initialValue: _choices[compound],
        isExpanded: true,
        decoration: InputDecoration(labelText: label),
        items: [
          for (final item in choices)
            DropdownMenuItem(
              value: item.value,
              child: Text(item.label, overflow: TextOverflow.ellipsis),
            ),
        ],
        onChanged:
            readOnly
                ? null
                : (value) => setState(() => _choices[compound] = value),
        validator:
            required
                ? (value) =>
                    value == null || value.isEmpty ? 'Заполните поле' : null
                : null,
      );
    }
    if (type == 'multi_select') {
      final choices = [
        for (final item in jsonList(field['choices']))
          ResourceChoice.fromJson(item),
      ];
      final selected = _multiChoices.putIfAbsent(compound, () => <String>{});
      return InputDecorator(
        decoration: InputDecoration(labelText: label),
        child: Column(
          children: [
            for (final item in choices)
              CheckboxListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Text(item.label),
                value: selected.contains(item.value),
                onChanged:
                    readOnly
                        ? null
                        : (checked) => setState(() {
                          if (checked == true) {
                            selected.add(item.value);
                          } else {
                            selected.remove(item.value);
                          }
                        }),
              ),
          ],
        ),
      );
    }
    if (type == 'file') {
      return InputDecorator(
        decoration: InputDecoration(labelText: label),
        child: const Text(
          'Загрузка файлов из мобильного приложения пока недоступна.',
        ),
      );
    }
    return TextFormField(
      controller: _controllers[compound],
      enabled: !readOnly,
      maxLines: type == 'text' ? 4 : 1,
      keyboardType: switch (type) {
        'integer' ||
        'number' => const TextInputType.numberWithOptions(decimal: true),
        'email' => TextInputType.emailAddress,
        'url' => TextInputType.url,
        _ => TextInputType.text,
      },
      decoration: InputDecoration(
        labelText: label,
        helperText: jsonString(field['help_text']),
      ),
      validator:
          required
              ? (value) =>
                  value == null || value.trim().isEmpty
                      ? 'Заполните поле'
                      : null
              : null,
    );
  }

  Map<String, dynamic> _extensionPayload() {
    final sections = <String, Map<String, dynamic>>{};
    for (final sectionObject in jsonList(
      jsonMap(_schema?['extension'])['sections'],
    )) {
      final section = jsonMap(sectionObject);
      final code = jsonString(section['code']);
      final values = <String, dynamic>{};
      for (final fieldObject in jsonList(section['fields'])) {
        final field = jsonMap(fieldObject);
        if (field['read_only'] == true) continue;
        final key = jsonString(field['key']);
        final compound = _key(code, key);
        final type = jsonString(field['type'], 'string');
        if (type == 'boolean' || type == 'bool') {
          values[key] = _booleans[compound] ?? false;
        } else if (type == 'select' || type == 'choice') {
          values[key] = _choices[compound];
        } else if (type == 'multi_select') {
          values[key] = (_multiChoices[compound] ?? const <String>{}).toList();
        } else if (type != 'file') {
          final raw = _controllers[compound]?.text.trim() ?? '';
          values[key] = switch (type) {
            'integer' => int.tryParse(raw),
            'number' => double.tryParse(raw),
            _ => raw,
          };
        }
      }
      sections[code] = values;
    }
    return {'sections': sections};
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final payload = <String, dynamic>{
        'company_id': int.tryParse(_companyId ?? ''),
        'resource_type': _resourceType,
        'extension': _extensionPayload(),
      };
      final repo = ref.read(resourcesRepositoryProvider);
      final response =
          _editing
              ? await repo.update(widget.resourceId!, payload)
              : await repo.create(payload);
      ref.invalidate(mobileResourcesProvider);
      if (_editing)
        ref.invalidate(mobileResourceDetailProvider(widget.resourceId!));
      if (!mounted) return;
      final resource = jsonMap(response['resource']);
      final id = jsonInt(resource['id'], widget.resourceId ?? 0);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(jsonString(response['message'], 'Сохранено'))),
      );
      context.go('/resources/$id');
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
}
