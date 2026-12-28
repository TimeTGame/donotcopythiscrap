import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sharix_mobile/src/core/providers/core_providers.dart';
import 'package:sharix_mobile/src/customer_settings/models/customer_settings_models.dart';
import 'package:sharix_mobile/src/customer_settings/presentation/customer_settings_providers.dart';
import 'package:sharix_mobile/src/location/models/address_models.dart';
import 'package:sharix_mobile/src/location/presentation/address_point_picker.dart';

class FrequentAddressFormScreen extends ConsumerStatefulWidget {
  const FrequentAddressFormScreen({super.key, this.addressId});

  final int? addressId;

  @override
  ConsumerState<FrequentAddressFormScreen> createState() =>
      _FrequentAddressFormScreenState();
}

class _FrequentAddressFormScreenState
    extends ConsumerState<FrequentAddressFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _addressController = TextEditingController();
  AddressPoint? _location;
  Object? _error;
  bool _loading = false;
  bool _saving = false;

  bool get _editing => widget.addressId != null;

  @override
  void initState() {
    super.initState();
    if (_editing) _load();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final item = await ref.read(
        frequentAddressProvider(widget.addressId!).future,
      );
      if (!mounted) return;
      _titleController.text = item.title;
      _addressController.text = item.address;
      setState(() => _location = item.location);
    } catch (error) {
      if (mounted) setState(() => _error = error);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _save() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    final location = _location;
    if (location == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Выберите точку на карте.')));
      return;
    }

    setState(() => _saving = true);
    try {
      final repository = ref.read(customerSettingsRepositoryProvider);
      if (_editing) {
        await repository.updateFrequentAddress(
          id: widget.addressId!,
          title: _titleController.text.trim(),
          address: _addressController.text.trim(),
          location: location,
        );
      } else {
        await repository.createFrequentAddress(
          title: _titleController.text.trim(),
          address: _addressController.text.trim(),
          location: location,
        );
      }
      ref.invalidate(frequentAddressesProvider);
      if (_editing) ref.invalidate(frequentAddressProvider(widget.addressId!));
      if (mounted) {
        if (context.canPop()) {
          context.pop(true);
        } else {
          context.go('/customer-settings/addresses');
        }
      }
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
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_error.toString(), textAlign: TextAlign.center),
              const SizedBox(height: 12),
              FilledButton(onPressed: _load, child: const Text('Повторить')),
            ],
          ),
        ),
      );
    }

    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            _editing ? 'Изменить частый адрес' : 'Новый частый адрес',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _titleController,
            maxLength: 150,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              labelText: 'Название',
              prefixIcon: Icon(Icons.label_outline),
              helperText: 'Например: Дом, Работа, Родители',
            ),
            validator:
                (value) =>
                    value == null || value.trim().isEmpty
                        ? 'Укажите название'
                        : null,
          ),
          const SizedBox(height: 12),
          AddressPointFormField(
            controller: _addressController,
            label: 'Адрес',
            prefixIcon: Icons.location_on_outlined,
            selection: _location,
            isRequired: true,
            onChanged: (_) {
              if (_location == null) return;
              setState(() => _location = null);
            },
            onSelected: (selection) {
              setState(() {
                _addressController.text =
                    selection.label.isEmpty
                        ? selection.point.coordinates
                        : selection.label;
                _location = selection.point;
              });
            },
          ),
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: _saving ? null : _save,
            icon: const Icon(Icons.save_outlined),
            label: Text(_saving ? 'Сохранение…' : 'Сохранить'),
          ),
        ],
      ),
    );
  }
}
