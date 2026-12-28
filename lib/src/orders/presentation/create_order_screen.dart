import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sharix_mobile/generated/l10n/app_localizations.dart';
import 'package:sharix_mobile/src/auth/data/session_controller.dart';
import 'package:sharix_mobile/src/core/providers/core_providers.dart';
import 'package:sharix_mobile/src/core/presentation/terminology.dart';
import 'package:sharix_mobile/src/customer_settings/models/customer_settings_models.dart';
import 'package:sharix_mobile/src/location/data/location_providers.dart';
import 'package:sharix_mobile/src/location/models/address_models.dart';
import 'package:sharix_mobile/src/orders/models/additional_spending_models.dart';
import 'package:sharix_mobile/src/orders/models/order_creation_prefill.dart';
import 'package:sharix_mobile/src/orders/models/order_execution_models.dart';
import 'package:sharix_mobile/src/orders/models/order_models.dart';
import 'package:sharix_mobile/src/orders/presentation/order_address_field.dart';
import 'package:sharix_mobile/src/orders/presentation/order_execution_initial_editor.dart';
import 'package:sharix_mobile/src/orders/presentation/order_provider_selector.dart';
import 'package:sharix_mobile/src/orders/presentation/order_providers.dart';
import 'package:sharix_mobile/src/orders/presentation/order_schedule_field.dart';
import 'package:sharix_mobile/src/profile/presentation/personal_client_status_card.dart';
import 'package:url_launcher/url_launcher.dart';

class CreateOrderScreen extends ConsumerStatefulWidget {
  const CreateOrderScreen({
    super.key,
    this.prefill = const CreateOrderPrefill(),
  });

  final CreateOrderPrefill prefill;

  @override
  ConsumerState<CreateOrderScreen> createState() => _CreateOrderScreenState();
}

class _CreateOrderScreenState extends ConsumerState<CreateOrderScreen> {
  final _form = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _start = TextEditingController();
  final _finish = TextEditingController();
  final _quantity = TextEditingController(text: '1');
  final _requestedDuration = TextEditingController();
  final _note = TextEditingController();
  final _additionalSpendingLimit = TextEditingController();

  OrderCreationOptions? _options;
  bool _loadingOptions = true;
  String? _optionsError;
  String? _prefillError;
  bool _corporate = false;
  int? _corpClientId;
  int? _categoryId;
  int? _serviceId;
  int? _providerId;
  bool _saving = false;
  AddressPoint? _locationStart;
  AddressPoint? _locationFinish;
  int? _startFrequentAddressId;
  int? _finishFrequentAddressId;
  bool _sameFinishAsStart = true;
  bool _approximateLocation = false;
  bool _startAddressTouched = false;
  bool _resolvingStartLocation = false;
  bool _resolvingFinishLocation = false;
  String? _startLocationHint;
  OrderScheduleMode _scheduleMode = OrderScheduleMode.now;
  DateTime? _timeStart;
  bool _includeFinishTime = false;
  DateTime? _timeFinishPlaced;
  String? _scheduleError;
  int? _executionServiceId;
  bool _executionSelectionInitialized = false;
  List<OrderExecutionInitialStageDraft> _executionStages = const [];
  bool _allowProviderPurchases = false;
  bool _allowProviderRelatedServices = false;
  bool _additionalSpendingUnlimited = false;
  String? _lastDurationUnit;
  Set<String> _providerRequirementIds = <String>{};

  @override
  void initState() {
    super.initState();
    final prefill = widget.prefill;
    _categoryId = prefill.categoryId;
    _serviceId = prefill.serviceId;
    _providerId = prefill.providerId;
    _locationStart = prefill.locationStart;
    _locationFinish = prefill.locationFinish;
    if (prefill.addressStart.isNotEmpty) {
      _start.text = prefill.addressStart;
    } else if (_locationStart != null) {
      _start.text = _locationStart!.coordinates;
    }
    if (prefill.addressFinish.isNotEmpty) {
      _finish.text = prefill.addressFinish;
    } else if (_locationFinish != null) {
      _finish.text = _locationFinish!.coordinates;
    }
    _startAddressTouched = prefill.hasStart;
    if (prefill.hasFinish) {
      _sameFinishAsStart = _sameAddressAndPoint(
        _start.text,
        _locationStart,
        _finish.text,
        _locationFinish,
      );
    } else {
      _copyStartToFinish();
    }
    if (prefill.hasTimeStart || prefill.hasTimeFinish) {
      _scheduleMode = OrderScheduleMode.scheduled;
      _timeStart = prefill.timeStart;
      _includeFinishTime = prefill.hasTimeFinish;
      _timeFinishPlaced = prefill.timeFinishPlaced;
    }
    Future.microtask(_initializeOptions);
    if (!prefill.hasStart) {
      Future.microtask(() => _useCurrentLocation(start: true, automatic: true));
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _start.dispose();
    _finish.dispose();
    _quantity.dispose();
    _requestedDuration.dispose();
    _note.dispose();
    _additionalSpendingLimit.dispose();
    super.dispose();
  }

  Future<void> _initializeOptions() async {
    try {
      var options = await _requestOptions();
      if (!options.personalAvailable && options.corporateClients.isNotEmpty) {
        _corporate = true;
        _corpClientId = options.corporateClients.first.id;
        options = await _requestOptions(corpClientId: _corpClientId);
      }
      if (!mounted) return;
      setState(() {
        _options = options;
        _loadingOptions = false;
        _normalizeSelections();
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _optionsError = error.toString();
        _loadingOptions = false;
      });
    }
  }

  Future<OrderCreationOptions> _requestOptions({int? corpClientId}) => ref
      .read(ordersRepositoryProvider)
      .creationOptions(
        corpClientId: corpClientId ?? (_corporate ? _corpClientId : null),
        categoryId: _categoryId,
        serviceId: _serviceId,
        providerId: _providerId,
        resourceId: widget.prefill.resourceId,
      );

  Future<void> _reloadOptions({bool clearService = false}) async {
    if (clearService) {
      if (!widget.prefill.serviceLocked) _serviceId = null;
      if (!widget.prefill.providerLocked) _providerId = null;
    }
    setState(() {
      _loadingOptions = true;
      _optionsError = null;
      _prefillError = null;
    });
    try {
      final options = await _requestOptions();
      if (!mounted) return;
      setState(() {
        _options = options;
        _normalizeSelections();
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _optionsError = error.toString());
    } finally {
      if (mounted) setState(() => _loadingOptions = false);
    }
  }

  void _normalizeSelections() {
    final options = _options;
    if (options == null) return;
    final prefill = widget.prefill;
    final errors = <String>[];
    bool hasServerError(Set<String> fields) => options.errors.any(
      (error) => fields.contains(error.field.trim().toLowerCase()),
    );

    if (_corporate && _corpClientId == null) {
      _corpClientId = options.selectedCorpClientId;
    }
    if (_corporate &&
        !options.corporateClients.any((item) => item.id == _corpClientId)) {
      _corpClientId =
          options.corporateClients.isEmpty
              ? null
              : options.corporateClients.first.id;
    }

    if (_categoryId == null &&
        options.categories.any(
          (item) => item.id == options.selectedCategoryId,
        )) {
      _categoryId = options.selectedCategoryId;
    }
    if (prefill.categoryLocked &&
        _categoryId == null &&
        !hasServerError({
          'category',
          'service_category',
          'service_category_id',
        })) {
      errors.add(
        AppLocalizations.of(context).orderCreatePrefillCategoryMissing,
      );
    }
    if (_categoryId != null &&
        !options.categories.any((item) => item.id == _categoryId)) {
      if (prefill.categoryLocked) {
        if (!hasServerError({
          'category',
          'service_category',
          'service_category_id',
        })) {
          errors.add(
            AppLocalizations.of(context).orderCreatePrefillCategoryUnavailable,
          );
        }
      } else {
        _categoryId = null;
      }
    }

    if (_serviceId == null &&
        options.services.any((item) => item.id == options.selectedServiceId)) {
      _serviceId = options.selectedServiceId;
    }
    if (prefill.serviceLocked &&
        _serviceId == null &&
        !hasServerError({'service', 'service_id'})) {
      errors.add(AppLocalizations.of(context).orderCreatePrefillTariffMissing);
    }
    if (_serviceId != null &&
        !options.services.any((item) => item.id == _serviceId)) {
      if (prefill.serviceLocked) {
        if (!hasServerError({'service', 'service_id'})) {
          errors.add(
            AppLocalizations.of(context).orderCreatePrefillTariffUnavailable,
          );
        }
      } else {
        _serviceId = null;
      }
    }

    if (_providerId == null &&
        options.providers.any(
          (item) => item.id == options.selectedProviderId,
        )) {
      _providerId = options.selectedProviderId;
    }
    final selectedProvider = _findProvider(options.providers, _providerId);
    if (_providerId != null && selectedProvider == null) {
      if (prefill.providerLocked) {
        if (!hasServerError({'provider', 'provider_id'})) {
          errors.add(
            AppLocalizations.of(context).orderCreatePrefillProviderUnavailable,
          );
        }
      } else {
        _providerId = null;
      }
    }

    final hasResourceError = hasServerError({'resource', 'resource_id'});
    if (!hasResourceError &&
        prefill.resourceId != null &&
        selectedProvider != null &&
        selectedProvider.resourceId != prefill.resourceId) {
      errors.add(
        AppLocalizations.of(context).orderCreatePrefillProviderResourceMismatch,
      );
    }
    if (!hasResourceError &&
        prefill.resourceId != null &&
        prefill.providerId == null &&
        _providerId == null) {
      errors.add(
        AppLocalizations.of(
          context,
        ).orderCreatePrefillProviderRequiredForResource,
      );
    }

    final selectedService = _selectedService(options);
    if (selectedService == null || !selectedService.usesQuantity) {
      _quantity.text = '1';
    }
    final durationUnit = selectedService?.orderDuration?.unit ?? '';
    if (_lastDurationUnit != durationUnit) {
      _requestedDuration.clear();
      _lastDurationUnit = durationUnit;
      if (durationUnit.isNotEmpty) {
        _includeFinishTime = false;
        _timeFinishPlaced = null;
      }
    }

    final availableRequirementIds =
        options.providerRequirements
            .map((item) => item.publicId)
            .where((value) => value.isNotEmpty)
            .toSet();
    _providerRequirementIds = _providerRequirementIds.intersection(
      availableRequirementIds,
    );

    _prefillError = errors.isEmpty ? null : errors.join('\n');
    _prefillTitleFromService();
    _syncExecutionSelection(options.execution);
  }

  void _syncExecutionSelection(OrderExecutionCreationOptions options) {
    final serviceId = options.serviceId ?? _serviceId;
    if (_executionSelectionInitialized && _executionServiceId == serviceId) {
      return;
    }
    _executionSelectionInitialized = true;
    _executionServiceId = serviceId;
    _executionStages = defaultInitialExecutionStages(options);
  }

  void _addExecutionTemplate(OrderExecutionTemplateOption template) {
    final options = _options?.execution;
    if (options == null ||
        !options.canEditInitialStages ||
        !template.canCreate) {
      return;
    }
    final count =
        _executionStages
            .where((item) => item.templatePublicId == template.templatePublicId)
            .length;
    if ((!template.allowMultiple && count > 0) ||
        (template.maxOccurrences != null &&
            count >= template.maxOccurrences!) ||
        (options.maxStageCount != null &&
            _executionStages.length >= options.maxStageCount!)) {
      return;
    }
    setState(() {
      _executionStages = [
        ..._executionStages,
        OrderExecutionInitialStageDraft(
          templatePublicId: template.templatePublicId,
        ),
      ];
    });
  }

  void _addCustomExecutionStage(OrderExecutionInitialStageDraft stage) {
    final options = _options?.execution;
    if (options == null ||
        !options.canEditInitialStages ||
        !options.canAddCustomInitialStage ||
        (options.maxStageCount != null &&
            _executionStages.length >= options.maxStageCount!)) {
      return;
    }
    setState(() => _executionStages = [..._executionStages, stage]);
  }

  void _removeExecutionStage(int index) {
    if (index < 0 || index >= _executionStages.length) return;
    setState(() {
      final next = [..._executionStages]..removeAt(index);
      _executionStages = next;
    });
  }

  void _moveExecutionStage(int from, int to) {
    final options = _options?.execution;
    if (options?.canReorderInitialStages != true ||
        from < 0 ||
        from >= _executionStages.length ||
        to < 0 ||
        to >= _executionStages.length ||
        from == to) {
      return;
    }
    setState(() {
      final next = [..._executionStages];
      final stage = next.removeAt(from);
      next.insert(to, stage);
      _executionStages = next;
    });
  }

  void _setExecutionBlocking(int index, bool value) {
    final options = _options?.execution;
    if (options?.canSetInitialBlocking != true ||
        index < 0 ||
        index >= _executionStages.length) {
      return;
    }
    setState(() {
      final next = [..._executionStages];
      next[index] = next[index].copyWith(blocksOrderCompletion: value);
      _executionStages = next;
    });
  }

  void _prefillTitleFromService() {
    if (_title.text.trim().isNotEmpty || _serviceId == null) return;
    final services = _options?.services ?? const [];
    for (final service in services) {
      if (service.id == _serviceId) {
        _title.text = service.name;
        return;
      }
    }
  }

  Future<void> _changeOrderType(bool corporate) async {
    if (_corporate == corporate) return;
    setState(() {
      _corporate = corporate;
      if (corporate) {
        final clients = _options?.corporateClients ?? const [];
        if (_corpClientId == null && clients.isNotEmpty) {
          _corpClientId = clients.first.id;
        }
      }
      if (!widget.prefill.categoryLocked) _categoryId = null;
      if (!widget.prefill.serviceLocked) _serviceId = null;
      if (!widget.prefill.providerLocked) _providerId = null;
    });
    await _reloadOptions();
  }

  void _applyFrequentAddress({
    required FrequentAddress address,
    required bool start,
  }) {
    final selection = address.toAddressSelection();
    if (selection == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppLocalizations.of(context).orderSavedAddressMissingCoordinates,
          ),
        ),
      );
      return;
    }

    if (start) {
      _applyStartSelection(selection, frequentAddressId: address.id);
    } else {
      _applyFinishSelection(selection, frequentAddressId: address.id);
    }
  }

  void _copyStartToFinish() {
    _finish.text = _start.text;
    _locationFinish = _locationStart;
    _finishFrequentAddressId = _startFrequentAddressId;
  }

  void _applyStartSelection(
    AddressSelection selection, {
    int? frequentAddressId,
    bool userInitiated = true,
  }) {
    if (widget.prefill.startLocked && userInitiated) return;
    if (userInitiated) _startAddressTouched = true;
    setState(() {
      _start.text =
          selection.label.isEmpty
              ? selection.point.coordinates
              : selection.label;
      _locationStart = selection.point;
      _startFrequentAddressId = frequentAddressId;
      _startLocationHint = null;
      if (_sameFinishAsStart) _copyStartToFinish();
    });
  }

  void _applyFinishSelection(
    AddressSelection selection, {
    int? frequentAddressId,
  }) {
    if (widget.prefill.finishLocked) return;
    setState(() {
      _finish.text =
          selection.label.isEmpty
              ? selection.point.coordinates
              : selection.label;
      _locationFinish = selection.point;
      _finishFrequentAddressId = frequentAddressId;
    });
  }

  void _onStartAddressChanged(String value) {
    if (widget.prefill.startLocked) return;
    _startAddressTouched = true;
    setState(() {
      _locationStart = null;
      _startFrequentAddressId = null;
      _startLocationHint = null;
      if (_sameFinishAsStart) {
        _finish.text = value;
        _locationFinish = null;
        _finishFrequentAddressId = null;
      }
    });
  }

  void _onFinishAddressChanged(String value) {
    if (widget.prefill.finishLocked) return;
    setState(() {
      _locationFinish = null;
      _finishFrequentAddressId = null;
    });
  }

  void _setSameFinishAsStart(bool value) {
    if (widget.prefill.finishLocked) return;
    setState(() {
      _sameFinishAsStart = value;
      if (value) _copyStartToFinish();
    });
  }

  Future<void> _useCurrentLocation({
    required bool start,
    bool automatic = false,
  }) async {
    if ((start && widget.prefill.startLocked) ||
        (!start && widget.prefill.finishLocked)) {
      return;
    }
    if (!mounted || (automatic && _startAddressTouched)) return;
    setState(() {
      if (start) {
        _resolvingStartLocation = true;
        if (!automatic) _startLocationHint = null;
      } else {
        _resolvingFinishLocation = true;
      }
    });
    try {
      final current = await ref.read(locationServiceProvider).current();
      if (current == null) {
        throw StateError(AppLocalizations.of(context).orderLocationUnavailable);
      }
      final point = AddressPoint(
        latitude: current.latitude,
        longitude: current.longitude,
      );
      AddressSelection selection;
      try {
        selection = await ref.read(geocodingRepositoryProvider).reverse(point);
      } catch (_) {
        selection = AddressSelection(label: point.coordinates, point: point);
      }
      if (!mounted || (automatic && _startAddressTouched)) return;
      if (start) {
        _applyStartSelection(selection, userInitiated: !automatic);
      } else {
        _applyFinishSelection(selection);
      }
    } catch (_) {
      if (!mounted) return;
      if (automatic) {
        setState(() {
          _startLocationHint =
              AppLocalizations.of(context).orderLocationAutoFailed;
        });
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context).orderLocationFailed),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          if (start) {
            _resolvingStartLocation = false;
          } else {
            _resolvingFinishLocation = false;
          }
        });
      }
    }
  }

  DateTime _defaultScheduledStart() {
    final value = DateTime.now().add(const Duration(hours: 1));
    final minutes = ((value.minute + 14) ~/ 15) * 15;
    return DateTime(
      value.year,
      value.month,
      value.day,
      value.hour,
    ).add(Duration(minutes: minutes));
  }

  void _changeScheduleMode(OrderScheduleMode mode) {
    if (widget.prefill.scheduleModeLocked) return;
    setState(() {
      _scheduleMode = mode;
      _scheduleError = null;
      if (mode == OrderScheduleMode.scheduled) {
        _timeStart ??= _defaultScheduledStart();
        if (_includeFinishTime) {
          _timeFinishPlaced ??= _timeStart!.add(const Duration(hours: 1));
        }
      } else {
        _includeFinishTime = false;
        _timeFinishPlaced = null;
      }
    });
  }

  void _changeIncludeFinishTime(bool value) {
    if (widget.prefill.finishTimeLocked) return;
    setState(() {
      _includeFinishTime = value;
      _scheduleError = null;
      if (value) {
        final start = _timeStart ?? _defaultScheduledStart();
        _timeStart = start;
        _timeFinishPlaced ??= start.add(const Duration(hours: 1));
      } else {
        _timeFinishPlaced = null;
      }
    });
  }

  bool _validateSchedule() {
    final durationRequested =
        _options == null
            ? false
            : _selectedService(_options!)?.orderDuration != null;
    if (_scheduleMode == OrderScheduleMode.now) {
      setState(() => _scheduleError = null);
      return true;
    }
    final start = _timeStart;
    String? error;
    if (start == null) {
      error = AppLocalizations.of(context).orderScheduleStartRequired;
    } else if (start.isBefore(DateTime.now())) {
      error = AppLocalizations.of(context).orderScheduleStartPast;
    } else if (_includeFinishTime && !durationRequested) {
      final finish = _timeFinishPlaced;
      if (finish == null) {
        error = AppLocalizations.of(context).orderScheduleFinishRequired;
      } else if (!finish.isAfter(start)) {
        error = AppLocalizations.of(context).orderScheduleFinishAfterStart;
      }
    }
    setState(() => _scheduleError = error);
    return error == null;
  }

  Future<void> _activatePersonalClient() async {
    final bootstrap = ref.read(sessionControllerProvider).value?.bootstrap;
    if (bootstrap == null || _saving) return;
    setState(() => _saving = true);
    try {
      await ref
          .read(clientProfileRepositoryProvider)
          .activate(fallback: bootstrap.client);
      await ref.read(sessionControllerProvider.notifier).refresh();
      await _reloadOptions();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppLocalizations.of(context).orderPersonalClientProfileCreated,
            ),
          ),
        );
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

  Future<void> _openClientAccount(String source) async {
    final uri = Uri.tryParse(source);
    if (uri == null ||
        !await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppLocalizations.of(context).orderPersonalClientCabinetOpenFailed,
            ),
          ),
        );
      }
    }
  }

  Future<void> _submit({required bool draft}) async {
    final options = _options;
    if (options == null || _optionsError != null) return;
    final blockingServerErrors = options.errors
        .where(_isPrefillRelatedError)
        .toList(growable: false);
    final executionUnavailable =
        options.execution.configured && !options.execution.available;
    if (_prefillError != null ||
        blockingServerErrors.isNotEmpty ||
        executionUnavailable) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            executionUnavailable
                ? AppLocalizations.of(context).orderExecutionUnavailable
                : AppLocalizations.of(context).orderPrefillFixMismatch,
          ),
        ),
      );
      return;
    }
    final formValid = _form.currentState!.validate();
    final scheduleValid = _validateSchedule();
    if (!formValid || !scheduleValid || _serviceId == null) return;
    if (_sameFinishAsStart) _copyStartToFinish();
    setState(() => _saving = true);
    final selectedService = _selectedService(options);
    final durationContract = selectedService?.orderDuration;
    try {
      final order = await ref
          .read(ordersRepositoryProvider)
          .create(
            CreateOrderDraft(
              serviceId: _serviceId!,
              serviceCategoryId: _categoryId,
              corpClientId: _corporate ? _corpClientId : null,
              providerId: _providerId,
              resourceId: widget.prefill.resourceId,
              title: _title.text.trim(),
              addressStart: _start.text.trim(),
              addressFinish: _finish.text.trim(),
              quantity:
                  (selectedService?.usesQuantity ?? false)
                      ? _quantity.text.trim().replaceAll(',', '.')
                      : '1',
              requestedDurationValue:
                  durationContract == null
                      ? null
                      : _requestedDuration.text.trim().replaceAll(',', '.'),
              requestedDurationUnit: durationContract?.unit,
              providerRequirementIds: _providerRequirementIds.toList(),
              note: _note.text.trim(),
              locationIsApproximate: _approximateLocation,
              locationStart:
                  _locationStart == null
                      ? null
                      : GeoPoint(
                        latitude: _locationStart!.latitude,
                        longitude: _locationStart!.longitude,
                      ),
              locationFinish:
                  _locationFinish == null
                      ? null
                      : GeoPoint(
                        latitude: _locationFinish!.latitude,
                        longitude: _locationFinish!.longitude,
                      ),
              timeStart:
                  _scheduleMode == OrderScheduleMode.scheduled
                      ? _timeStart
                      : null,
              timeFinishPlaced:
                  _scheduleMode == OrderScheduleMode.scheduled &&
                          _includeFinishTime &&
                          durationContract == null
                      ? _timeFinishPlaced
                      : null,
              executionStages:
                  options.execution.canEditInitialStages
                      ? List.unmodifiable(_executionStages)
                      : null,
              draft: draft,
            ),
          );
      final spendingDraft = AdditionalSpendingPolicyDraft(
        allowProviderPurchases: _allowProviderPurchases,
        allowProviderRelatedServices: _allowProviderRelatedServices,
        unlimited: _additionalSpendingUnlimited,
        limitAmount: _additionalSpendingLimit.text.trim(),
      );
      try {
        await ref
            .read(ordersRepositoryProvider)
            .updateAdditionalSpendingPolicy(order.id, spendingDraft);
      } catch (error) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                AppLocalizations.of(
                  context,
                ).additionalSpendingPolicyUpdateFailed,
              ),
            ),
          );
        }
      }
      ref.invalidate(ordersPageProvider);
      ref.invalidate(additionalSpendingProvider(order.id));
      if (mounted) context.go('/orders/${order.id}');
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

  bool _isPrefillRelatedError(OrderFormError error) {
    final field = error.field.trim().toLowerCase();
    return switch (field) {
      'resource' || 'resource_id' => widget.prefill.hasResource,
      'provider' || 'provider_id' => widget.prefill.providerLocked,
      'service' || 'service_id' => widget.prefill.serviceLocked,
      'service_category' ||
      'service_category_id' ||
      'category' => widget.prefill.categoryLocked,
      _ => false,
    };
  }

  bool _categoryAllowsApproximateLocation(OrderCreationOptions? options) {
    if (options == null) return false;
    for (final item in options.categories) {
      if (item.id == _categoryId) return item.allowApproximateLocation;
    }
    return false;
  }

  ServiceBrief? _selectedService(OrderCreationOptions options) {
    for (final item in options.services) {
      if (item.id == _serviceId) return item;
    }
    return null;
  }

  String? _validateRequestedDuration(
    String? raw,
    OrderDurationContract? contract,
  ) {
    if (contract == null) return null;
    final value = (raw ?? '').trim().replaceAll(',', '.');
    final l10n = AppLocalizations.of(context);
    if (value.isEmpty) return l10n.orderRequestedDurationRequired;
    if (!RegExp(r'^\d{1,7}(?:\.\d{1,2})?$').hasMatch(value)) {
      return l10n.orderRequestedDurationInvalid;
    }
    final parsed = double.tryParse(value);
    if (parsed == null || !parsed.isFinite || parsed <= 0) {
      return l10n.orderRequestedDurationInvalid;
    }
    if (contract.calendar && parsed != parsed.truncateToDouble()) {
      return l10n.orderRequestedDurationCalendarInteger;
    }
    return null;
  }

  String? _validateQuantity(String? raw) {
    final value = (raw ?? '').trim().replaceAll(',', '.');
    if (value.isEmpty)
      return AppLocalizations.of(context).orderQuantityRequired;
    if (!RegExp(r'^\d{1,9}(?:\.\d{1,3})?$').hasMatch(value)) {
      return AppLocalizations.of(context).orderQuantityPrecision;
    }
    final parsed = double.tryParse(value);
    if (parsed == null || !parsed.isFinite || parsed <= 0) {
      return AppLocalizations.of(context).orderQuantityPositive;
    }
    return null;
  }

  String _categoryTitle(OrderCreationOptions options, String categoryTerm) {
    for (final item in options.categories) {
      if (item.id == _categoryId) return item.title;
    }
    return _categoryId == null
        ? AppLocalizations.of(context).orderNotDetermined
        : '$categoryTerm #$_categoryId';
  }

  String _serviceTitle(OrderCreationOptions options, String tariffTerm) {
    for (final item in options.services) {
      if (item.id == _serviceId) {
        return item.price == null || item.price!.isEmpty
            ? item.name
            : '${item.name} — ${item.price}';
      }
    }
    return _serviceId == null
        ? AppLocalizations.of(context).orderNotDetermined
        : '$tariffTerm #$_serviceId';
  }

  String _providerTitle(OrderCreationOptions options, String executorTerm) {
    final provider = _findProvider(options.providers, _providerId);
    if (provider != null) return provider.title;
    return _providerId == null
        ? AppLocalizations.of(context).orderNotDetermined
        : '$executorTerm #$_providerId';
  }

  @override
  Widget build(BuildContext context) {
    final options = _options;
    final selectedService = options == null ? null : _selectedService(options);
    final profile = ref.watch(buildProfileProvider);
    final session = ref.watch(sessionControllerProvider).value;
    final manifest = session?.manifest;
    final l10n = AppLocalizations.of(context);
    final categoryTerm = mobileTerm(manifest, l10n, 'service_category');
    final tariffTerm = mobileTerm(manifest, l10n, 'tariff');
    final executorTerm = mobileTerm(manifest, l10n, 'executor');
    final executorPlural = mobileTerm(manifest, l10n, 'executor', 'plural');
    final corporateClientTerm = mobileTerm(manifest, l10n, 'corporate_client');
    final customerSettingsEnabled =
        session != null &&
        customerOrderSettingsAvailable(
          profile: profile,
          manifest: session.manifest,
          bootstrap: session.bootstrap,
        );
    final frequentAddressesEnabled =
        customerSettingsEnabled &&
        session.bootstrap?.canManageFrequentAddresses == true;
    final preferredProvidersEnabled =
        customerSettingsEnabled &&
        session.bootstrap?.canManagePreferredProviders == true;
    final contextAvailable =
        _corporate ? _corpClientId != null : options?.personalAvailable == true;
    final blockingServerErrors =
        options?.errors.where(_isPrefillRelatedError).toList(growable: false) ??
        const <OrderFormError>[];
    final blockingExecutionError =
        options?.execution.configured == true &&
        options?.execution.available != true;
    final blockingOptionsError =
        _prefillError != null ||
        blockingServerErrors.isNotEmpty ||
        blockingExecutionError;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l10n.orderCreateTitle,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              if (widget.prefill.hasAnyValue) ...[
                const SizedBox(height: 12),
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.lock_outline),
                    title: Text(l10n.orderPrefillLockedTitle),
                    subtitle: Text(l10n.orderPrefillLockedHelp),
                  ),
                ),
              ],
              const SizedBox(height: 16),
              if (_loadingOptions) const LinearProgressIndicator(),
              if (_optionsError != null) ...[
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(_optionsError!),
                        const SizedBox(height: 8),
                        OutlinedButton(
                          onPressed: _reloadOptions,
                          child: Text(l10n.commonRetry),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
              ],
              if (options != null) ...[
                if (options.corporateEnabled &&
                    options.corporateClients.isNotEmpty) ...[
                  DropdownButtonFormField<bool>(
                    key: ValueKey('order-type-$_corporate'),
                    initialValue: _corporate,
                    decoration: InputDecoration(labelText: l10n.orderTypeLabel),
                    items: [
                      DropdownMenuItem(
                        value: false,
                        enabled: options.personalAvailable,
                        child: Text(l10n.orderPersonalType),
                      ),
                      DropdownMenuItem(
                        value: true,
                        child: Text(l10n.orderCorporateType),
                      ),
                    ],
                    onChanged:
                        _loadingOptions
                            ? null
                            : (value) {
                              if (value != null) _changeOrderType(value);
                            },
                  ),
                  const SizedBox(height: 12),
                ],
                if (!options.personalAvailable && !_corporate) ...[
                  PersonalClientStatusCard(
                    reason: options.personalReason,
                    canActivateLocally: options.personalCanActivateLocally,
                    accountUrl: options.personalAccountUrl,
                    busy: _saving,
                    onActivate: _activatePersonalClient,
                    onOpenAccount:
                        () => _openClientAccount(options.personalAccountUrl),
                  ),
                  const SizedBox(height: 12),
                ],
                if (_corporate) ...[
                  DropdownButtonFormField<int>(
                    key: ValueKey('corp-client-$_corpClientId'),
                    initialValue: _corpClientId,
                    isExpanded: true,
                    decoration: InputDecoration(labelText: corporateClientTerm),
                    items: [
                      for (final item in options.corporateClients)
                        DropdownMenuItem(
                          value: item.id,
                          child: Text(
                            item.title,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged:
                        _loadingOptions
                            ? null
                            : (value) {
                              setState(() {
                                _corpClientId = value;
                                if (!widget.prefill.categoryLocked) {
                                  _categoryId = null;
                                }
                                if (!widget.prefill.serviceLocked) {
                                  _serviceId = null;
                                }
                                if (!widget.prefill.providerLocked) {
                                  _providerId = null;
                                }
                              });
                              _reloadOptions();
                            },
                    validator:
                        (value) =>
                            value == null ? l10n.orderChooseOrganization : null,
                  ),
                  const SizedBox(height: 12),
                ],
                if (widget.prefill.categoryLocked)
                  _LockedPrefillField(
                    label: categoryTerm,
                    value: _categoryTitle(options, categoryTerm),
                  )
                else
                  DropdownButtonFormField<int>(
                    key: ValueKey('category-$_categoryId'),
                    initialValue: _categoryId,
                    isExpanded: true,
                    decoration: InputDecoration(labelText: categoryTerm),
                    items: [
                      for (final item in options.categories)
                        DropdownMenuItem(
                          value: item.id,
                          child: Text(
                            item.title,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged:
                        _loadingOptions
                            ? null
                            : (value) {
                              setState(() {
                                _categoryId = value;
                                if (!_categoryAllowsApproximateLocation(
                                  options,
                                )) {
                                  _approximateLocation = false;
                                }
                              });
                              _reloadOptions(clearService: true);
                            },
                    validator:
                        (value) =>
                            value == null
                                ? l10n.orderChooseValue(
                                  categoryTerm.toLowerCase(),
                                )
                                : null,
                  ),
                const SizedBox(height: 12),
                if (widget.prefill.serviceLocked)
                  _LockedPrefillField(
                    label: tariffTerm,
                    value: _serviceTitle(options, tariffTerm),
                  )
                else
                  DropdownButtonFormField<int>(
                    key: ValueKey('service-$_serviceId'),
                    initialValue: _serviceId,
                    isExpanded: true,
                    decoration: InputDecoration(labelText: tariffTerm),
                    items: [
                      for (final item in options.services)
                        DropdownMenuItem(
                          value: item.id,
                          child: Text(
                            item.price == null || item.price!.isEmpty
                                ? item.name
                                : '${item.name} — ${item.price}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged:
                        _loadingOptions
                            ? null
                            : (value) {
                              setState(() {
                                _serviceId = value;
                                _quantity.text = '1';
                                _requestedDuration.clear();
                                _lastDurationUnit = null;
                                if (!widget.prefill.providerLocked) {
                                  _providerId = null;
                                }
                                _prefillTitleFromService();
                              });
                              _reloadOptions();
                            },
                    validator:
                        (value) =>
                            value == null
                                ? l10n.orderChooseValue(
                                  tariffTerm.toLowerCase(),
                                )
                                : null,
                  ),
                if (_serviceId != null &&
                    (selectedService?.usesQuantity ?? false)) ...[
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _quantity,
                    enabled: !_loadingOptions && !_saving,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: InputDecoration(
                      labelText: l10n.orderQuantityLabel,
                      helperText:
                          selectedService?.price?.isNotEmpty == true
                              ? '$tariffTerm: ${selectedService!.price}'
                              : l10n.orderQuantityHelp,
                    ),
                    validator: _validateQuantity,
                  ),
                ],
                if (selectedService?.orderDuration case final contract?) ...[
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _requestedDuration,
                    enabled: !_loadingOptions && !_saving,
                    keyboardType: TextInputType.numberWithOptions(
                      decimal: !contract.calendar,
                    ),
                    decoration: InputDecoration(
                      labelText:
                          '${l10n.orderRequestedDurationLabel}, ${_durationUnitLabel(l10n, contract.unit, contract.unitLabel)}',
                      helperText:
                          AppLocalizations.of(
                            context,
                          ).orderRequestedDurationHelp,
                    ),
                    validator:
                        (value) => _validateRequestedDuration(value, contract),
                  ),
                ],
                if (_serviceId != null) ...[
                  const SizedBox(height: 12),
                  if (widget.prefill.providerLocked)
                    _LockedPrefillField(
                      label: executorTerm,
                      value: _providerTitle(options, executorTerm),
                      reason:
                          widget.prefill.resourceId == null
                              ? l10n.orderLockedPrefillDefault
                              : l10n.orderLockedPrefillResource(
                                widget.prefill.resourceId!,
                              ),
                    )
                  else
                    OrderProviderSelector(
                      providers: options.providers,
                      selectedId: _providerId,
                      enabled: !_loadingOptions,
                      canManagePreferences: preferredProvidersEnabled,
                      executorSingular: executorTerm,
                      executorPlural: executorPlural,
                      tariffSingular: tariffTerm,
                      onChanged: (value) {
                        setState(() => _providerId = value);
                        _reloadOptions();
                      },
                      onManagePreferences:
                          preferredProvidersEnabled
                              ? () async {
                                await context.push(
                                  '/customer-settings/preferred-providers',
                                );
                                if (mounted) await _reloadOptions();
                              }
                              : null,
                    ),
                ],
                if (options.providerRequirements.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Card(
                    margin: EdgeInsets.zero,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.orderProviderRequirementsTitle,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            l10n.orderProviderRequirementsHelp,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          const SizedBox(height: 8),
                          for (final requirement
                              in options.providerRequirements)
                            CheckboxListTile(
                              contentPadding: EdgeInsets.zero,
                              dense: true,
                              value: _providerRequirementIds.contains(
                                requirement.publicId,
                              ),
                              title: Text(requirement.title),
                              subtitle:
                                  requirement.level.isEmpty
                                      ? null
                                      : Text(requirement.level),
                              onChanged:
                                  _loadingOptions || _saving
                                      ? null
                                      : (checked) {
                                        setState(() {
                                          final next = <String>{
                                            ..._providerRequirementIds,
                                          };
                                          if (checked == true) {
                                            next.add(requirement.publicId);
                                          } else {
                                            next.remove(requirement.publicId);
                                          }
                                          _providerRequirementIds = next;
                                        });
                                      },
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
                if (_prefillError != null || options.errors.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            blockingOptionsError
                                ? l10n.orderPrefillInvalidTitle
                                : l10n.orderCheckParametersTitle,
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                          if (_prefillError != null) ...[
                            const SizedBox(height: 8),
                            Text(_prefillError!),
                          ],
                          for (final error in options.errors)
                            Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Text('• ${error.message}'),
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
                if (options.execution.configured) ...[
                  const SizedBox(height: 12),
                  OrderExecutionInitialEditor(
                    options: options.execution,
                    stages: _executionStages,
                    enabled: !_loadingOptions && !_saving,
                    onAddTemplate: _addExecutionTemplate,
                    onAddCustom: _addCustomExecutionStage,
                    onRemove: _removeExecutionStage,
                    onMove: _moveExecutionStage,
                    onBlockingChanged: _setExecutionBlocking,
                  ),
                ],
              ],
              const SizedBox(height: 12),
              Card(
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        AppLocalizations.of(context).additionalSpendingTitle,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      SwitchListTile.adaptive(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          AppLocalizations.of(
                            context,
                          ).additionalSpendingPurchasesAllowed,
                        ),
                        value: _allowProviderPurchases,
                        onChanged:
                            _saving
                                ? null
                                : (value) => setState(
                                  () => _allowProviderPurchases = value,
                                ),
                      ),
                      SwitchListTile.adaptive(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          AppLocalizations.of(
                            context,
                          ).additionalSpendingRelatedAllowed,
                        ),
                        value: _allowProviderRelatedServices,
                        onChanged:
                            _saving
                                ? null
                                : (value) => setState(
                                  () => _allowProviderRelatedServices = value,
                                ),
                      ),
                      if (_allowProviderPurchases ||
                          _allowProviderRelatedServices) ...[
                        SwitchListTile.adaptive(
                          contentPadding: EdgeInsets.zero,
                          title: Text(
                            AppLocalizations.of(
                              context,
                            ).additionalSpendingUnlimited,
                          ),
                          value: _additionalSpendingUnlimited,
                          onChanged:
                              _saving
                                  ? null
                                  : (value) => setState(
                                    () => _additionalSpendingUnlimited = value,
                                  ),
                        ),
                        if (!_additionalSpendingUnlimited)
                          TextFormField(
                            controller: _additionalSpendingLimit,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration: InputDecoration(
                              labelText:
                                  AppLocalizations.of(
                                    context,
                                  ).additionalSpendingLimit,
                              suffixText: 'RUB',
                            ),
                            validator: (value) {
                              if (!(_allowProviderPurchases ||
                                      _allowProviderRelatedServices) ||
                                  _additionalSpendingUnlimited) {
                                return null;
                              }
                              final normalized = (value ?? '').replaceAll(
                                ',',
                                '.',
                              );
                              final amount = double.tryParse(normalized);
                              if (amount == null || amount < 0) {
                                return AppLocalizations.of(
                                  context,
                                ).additionalSpendingLimit;
                              }
                              return null;
                            },
                          ),
                      ],
                      const SizedBox(height: 8),
                      Text(
                        AppLocalizations.of(
                          context,
                        ).additionalSpendingImpactHelp,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _title,
                decoration: InputDecoration(labelText: l10n.orderTitleLabel),
                validator:
                    (value) =>
                        value == null || value.trim().isEmpty
                            ? l10n.orderTitleRequired
                            : null,
              ),
              const SizedBox(height: 12),
              OrderScheduleField(
                mode: _scheduleMode,
                start: _timeStart,
                includeFinish: _includeFinishTime,
                finish: _timeFinishPlaced,
                errorText: _scheduleError,
                modeLocked: widget.prefill.scheduleModeLocked,
                startLocked: widget.prefill.startTimeLocked,
                finishLocked: widget.prefill.finishTimeLocked,
                allowFinish: selectedService?.orderDuration == null,
                onModeChanged: _changeScheduleMode,
                onStartChanged: (value) {
                  if (widget.prefill.startTimeLocked) return;
                  setState(() {
                    _timeStart = value;
                    _scheduleError = null;
                    if (_includeFinishTime &&
                        (_timeFinishPlaced == null ||
                            !_timeFinishPlaced!.isAfter(value))) {
                      _timeFinishPlaced = value.add(const Duration(hours: 1));
                    }
                  });
                },
                onIncludeFinishChanged: _changeIncludeFinishTime,
                onFinishChanged: (value) {
                  if (widget.prefill.finishTimeLocked) return;
                  setState(() {
                    _timeFinishPlaced = value;
                    _scheduleError = null;
                  });
                },
              ),
              const SizedBox(height: 12),
              OrderAddressField(
                controller: _start,
                label: l10n.orderStartPlace,
                prefixIcon: Icons.trip_origin,
                selection: _locationStart,
                selectedFrequentAddressId: _startFrequentAddressId,
                frequentAddressesEnabled: frequentAddressesEnabled,
                loadingCurrentLocation: _resolvingStartLocation,
                helperText: _startLocationHint,
                locked: widget.prefill.startLocked,
                isRequired: true,
                onChanged: _onStartAddressChanged,
                onSelected: _applyStartSelection,
                onFrequentAddressSelected:
                    (address) =>
                        _applyFrequentAddress(address: address, start: true),
                onUseCurrentLocation: () => _useCurrentLocation(start: true),
              ),
              if (_categoryAllowsApproximateLocation(options)) ...[
                const SizedBox(height: 8),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _approximateLocation,
                  title: Text(
                    AppLocalizations.of(context).orderApproximateLocationTitle,
                  ),
                  subtitle: Text(
                    AppLocalizations.of(context).orderApproximateLocationHelp,
                  ),
                  onChanged:
                      _saving
                          ? null
                          : (value) {
                            setState(() {
                              _approximateLocation = value ?? false;
                              if (_approximateLocation) {
                                _locationStart = null;
                                _locationFinish = null;
                                _sameFinishAsStart = true;
                                _finish.text = _start.text;
                              }
                            });
                          },
                ),
              ],
              const SizedBox(height: 8),
              Card(
                margin: EdgeInsets.zero,
                child: SwitchListTile.adaptive(
                  title: Text(l10n.orderFinishSamePlaceTitle),
                  subtitle: Text(
                    _sameFinishAsStart
                        ? l10n.orderFinishSamePlaceYes
                        : l10n.orderFinishSamePlaceNo,
                  ),
                  secondary: const Icon(Icons.flag_outlined),
                  value: _sameFinishAsStart,
                  onChanged:
                      widget.prefill.finishLocked
                          ? null
                          : _setSameFinishAsStart,
                ),
              ),
              if (!_sameFinishAsStart) ...[
                const SizedBox(height: 8),
                OrderAddressField(
                  controller: _finish,
                  label: l10n.orderFinishPlace,
                  prefixIcon: Icons.flag_outlined,
                  selection: _locationFinish,
                  selectedFrequentAddressId: _finishFrequentAddressId,
                  frequentAddressesEnabled: frequentAddressesEnabled,
                  loadingCurrentLocation: _resolvingFinishLocation,
                  locked: widget.prefill.finishLocked,
                  isRequired: true,
                  onChanged: _onFinishAddressChanged,
                  onSelected: _applyFinishSelection,
                  onFrequentAddressSelected:
                      (address) =>
                          _applyFrequentAddress(address: address, start: false),
                  onUseCurrentLocation: () => _useCurrentLocation(start: false),
                ),
              ],
              const SizedBox(height: 12),
              TextFormField(
                controller: _note,
                maxLines: 4,
                decoration: InputDecoration(labelText: l10n.commonComment),
              ),
              const SizedBox(height: 20),
              FilledButton(
                onPressed:
                    _saving ||
                            _loadingOptions ||
                            !contextAvailable ||
                            _optionsError != null ||
                            blockingOptionsError
                        ? null
                        : () => _submit(draft: false),
                child: Text(l10n.orderPlaceAction),
              ),
              const SizedBox(height: 8),
              OutlinedButton(
                onPressed:
                    _saving ||
                            _loadingOptions ||
                            !contextAvailable ||
                            _optionsError != null ||
                            blockingOptionsError
                        ? null
                        : () => _submit(draft: true),
                child: Text(l10n.orderSaveDraftAction),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _LockedPrefillField extends StatelessWidget {
  const _LockedPrefillField({
    required this.label,
    required this.value,
    this.reason,
  });

  final String label;
  final String value;
  final String? reason;

  @override
  Widget build(BuildContext context) {
    return InputDecorator(
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: const Icon(Icons.lock_outline),
        helperText:
            reason ?? AppLocalizations.of(context).orderLockedPrefillDefault,
      ),
      child: Text(value, maxLines: 2, overflow: TextOverflow.ellipsis),
    );
  }
}

String _durationUnitLabel(AppLocalizations l10n, String unit, String fallback) {
  switch (unit) {
    case 'minutes':
      return l10n.durationUnitMinutes;
    case 'hours':
      return l10n.durationUnitHours;
    case 'days':
      return l10n.durationUnitDays;
    case 'weeks':
      return l10n.durationUnitWeeks;
    case 'months':
      return l10n.durationUnitMonths;
    case 'years':
      return l10n.durationUnitYears;
    default:
      return fallback.isEmpty ? unit : fallback;
  }
}

OrderProviderOption? _findProvider(
  List<OrderProviderOption> providers,
  int? providerId,
) {
  if (providerId == null) return null;
  for (final provider in providers) {
    if (provider.id == providerId) return provider;
  }
  return null;
}

bool _sameAddressAndPoint(
  String firstAddress,
  AddressPoint? firstPoint,
  String secondAddress,
  AddressPoint? secondPoint,
) {
  if (firstPoint != null && secondPoint != null) {
    final sameLatitude =
        (firstPoint.latitude - secondPoint.latitude).abs() < 0.0000001;
    final sameLongitude =
        (firstPoint.longitude - secondPoint.longitude).abs() < 0.0000001;
    return sameLatitude && sameLongitude;
  }
  final first = firstAddress.trim().toLowerCase();
  final second = secondAddress.trim().toLowerCase();
  return first.isNotEmpty && first == second;
}
