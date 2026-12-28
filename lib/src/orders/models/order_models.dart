import 'package:sharix_mobile/src/core/models/mobile_models.dart';
import 'package:sharix_mobile/src/core/utils/json.dart';
import 'package:sharix_mobile/src/location/models/order_location_models.dart';
import 'package:sharix_mobile/src/orders/models/order_execution_models.dart';

class GeoPoint {
  const GeoPoint({
    required this.latitude,
    required this.longitude,
    this.accuracy,
  });

  factory GeoPoint.fromJson(Object? value) {
    if (value is String) {
      final parts = value.split(',').map((item) => item.trim()).toList();
      if (parts.length >= 2) {
        return GeoPoint(
          latitude: double.tryParse(parts[0]) ?? 0,
          longitude: double.tryParse(parts[1]) ?? 0,
        );
      }
    }
    final json = jsonMap(value);
    return GeoPoint(
      latitude: jsonDoubleOrNull(json['latitude'] ?? json['lat']) ?? 0,
      longitude:
          jsonDoubleOrNull(json['longitude'] ?? json['lon'] ?? json['lng']) ??
          0,
      accuracy: jsonDoubleOrNull(json['accuracy']),
    );
  }

  final double latitude;
  final double longitude;
  final double? accuracy;

  Map<String, dynamic> toJson() => {
    'latitude': latitude,
    'longitude': longitude,
    if (accuracy != null) 'accuracy': accuracy,
  };
}

class OrderAction {
  const OrderAction({
    required this.code,
    required this.title,
    required this.available,
    required this.reason,
    this.transport = 'xmpp_request',
    this.requiresLocation = false,
  });

  factory OrderAction.fromJson(Map<String, dynamic> json) => OrderAction(
    code: jsonString(json['code'] ?? json['action_code'] ?? json['action']),
    title:
        firstNonEmpty([
          json['title'],
          json['name'],
          json['label'],
          json['display_name'],
        ]) ??
        jsonString(json['code']),
    available: jsonBool(json['available'], true),
    reason: jsonString(json['reason']),
    transport:
        jsonString(json['transport']).isEmpty
            ? 'xmpp_request'
            : jsonString(json['transport']),
    requiresLocation: jsonBool(json['requires_location']),
  );

  final String code;
  final String title;
  final bool available;
  final String reason;
  final String transport;
  final bool requiresLocation;
}

bool _isAvailableOrderAction(Object? value) {
  final action = jsonMap(value);
  return !action.containsKey('available') || jsonBool(action['available']);
}

class OrderParty {
  const OrderParty({
    required this.id,
    required this.displayName,
    this.rating,
    this.username,
  });

  factory OrderParty.fromJson(Object? value) {
    final json = jsonMap(value);
    final nestedUser = jsonMap(json['user']);
    final source = nestedUser.isNotEmpty ? nestedUser : json;
    final ratingSummary = jsonMap(json['rating_summary']);
    return OrderParty(
      id: jsonInt(source['id'] ?? json['id']),
      displayName:
          firstNonEmpty([
            source['display_name'],
            source['full_name'],
            source['name'],
            source['username'],
            json['display_name'],
          ]) ??
          '',
      username: firstNonEmpty([source['username'], json['username']]),
      rating: jsonDoubleOrNull(json['rating'] ?? ratingSummary['average']),
    );
  }

  final int id;
  final String displayName;
  final double? rating;
  final String? username;
}

class OrderDurationContract {
  const OrderDurationContract({
    required this.unit,
    required this.unitLabel,
    required this.required,
    required this.calendar,
  });

  factory OrderDurationContract.fromJson(Object? value) {
    final json = jsonMap(value);
    return OrderDurationContract(
      unit: jsonString(json['unit']),
      unitLabel: jsonString(json['unit_label']),
      required: jsonBool(json['required']),
      calendar: jsonBool(json['calendar']),
    );
  }

  final String unit;
  final String unitLabel;
  final bool required;
  final bool calendar;

  bool get isConfigured => unit.isNotEmpty;
}

class ServiceBrief {
  const ServiceBrief({
    required this.id,
    required this.name,
    this.price,
    this.categoryId,
    this.effectivePriceType,
    this.usesQuantity = false,
    this.orderDuration,
  });

  factory ServiceBrief.fromJson(Object? value) {
    final json = jsonMap(value);
    final category = jsonMap(json['category'] ?? json['service_category']);
    final pricing = jsonMap(json['pricing']);
    final effectivePriceType =
        firstNonEmpty([
          json['effective_price_type'],
          json['price_type'],
          pricing['price_type'],
        ]) ??
        '';
    return ServiceBrief(
      id: jsonInt(json['id']),
      name: firstNonEmpty([json['title'], json['caption'], json['name']]) ?? '',
      price: firstNonEmpty([
        pricing['summary'],
        json['pricing_label'],
        json['price'],
        json['price_amount'],
      ]),
      categoryId: jsonInt(
        category['id'] ?? json['category_id'] ?? json['service_category_id'],
      ),
      effectivePriceType: effectivePriceType,
      usesQuantity:
          json.containsKey('uses_quantity')
              ? jsonBool(json['uses_quantity'])
              : const {'3', '5', '6'}.contains(effectivePriceType),
      orderDuration: _orderDurationOrNull(json['order_duration']),
    );
  }

  final int id;
  final String name;
  final String? price;
  final int? categoryId;
  final String? effectivePriceType;
  final bool usesQuantity;
  final OrderDurationContract? orderDuration;
}

OrderDurationContract? _orderDurationOrNull(Object? value) {
  final json = jsonMap(value);
  if (json.isEmpty) return null;
  final contract = OrderDurationContract.fromJson(json);
  return contract.isConfigured ? contract : null;
}

class OrderRatingOption {
  const OrderRatingOption({
    required this.code,
    required this.label,
    required this.shortLabel,
    required this.description,
  });

  factory OrderRatingOption.fromJson(Map<String, dynamic> json) =>
      OrderRatingOption(
        code: jsonString(json['code']),
        label: jsonString(json['label']),
        shortLabel: jsonString(json['short_label']),
        description: jsonString(json['description']),
      );

  final String code;
  final String label;
  final String shortLabel;
  final String description;
}

class ProviderRequirementItem {
  const ProviderRequirementItem({
    required this.publicId,
    required this.title,
    required this.level,
    required this.origin,
    this.satisfied,
  });

  factory ProviderRequirementItem.fromJson(Object? value) {
    final json = jsonMap(value);
    return ProviderRequirementItem(
      publicId: jsonString(json['public_id']),
      title: firstNonEmpty([json['title'], json['reference_code']]) ?? '',
      level: jsonString(json['level']),
      origin: jsonString(json['origin']),
      satisfied:
          json.containsKey('satisfied') ? jsonBool(json['satisfied']) : null,
    );
  }

  final String publicId;
  final String title;
  final String level;
  final String origin;
  final bool? satisfied;

  bool get isOrderDelta => origin == 'order';
}

class OrderModel {
  const OrderModel({
    required this.id,
    required this.title,
    required this.statusCode,
    required this.statusName,
    required this.service,
    required this.price,
    required this.quantity,
    this.requestedDurationValue,
    this.requestedDurationUnit = '',
    required this.client,
    required this.createdBy,
    required this.corporateClientTitle,
    required this.corporateRepresentative,
    required this.receiver,
    required this.provider,
    required this.addressStart,
    required this.addressFinish,
    required this.locationStart,
    required this.locationFinish,
    required this.locationStartReal,
    required this.locationFinishReal,
    required this.locationType,
    required this.locationIsApproximate,
    required this.actions,
    required this.createdAt,
    required this.updatedAt,
    required this.asap,
    required this.timeStart,
    required this.timeFinishPlaced,
    required this.timeFinishPredicted,
    required this.timeFinishReal,
    required this.ratingState,
    required this.paymentState,
    required this.providerRequirementsInherited,
    required this.providerRequirementsEffective,
    required this.providerRequirementsDelta,
    required this.raw,
  });

  factory OrderModel.fromJson(Map<String, dynamic> json) {
    final statusInfo = jsonMap(json['status_info']);
    final statusUi = jsonMap(json['status_ui']);
    final rawStatus = json['status'];
    final client = jsonMap(json['client']);
    final createdBy = jsonMap(json['created_by']);
    final corporateClient = jsonMap(json['corp_client']);
    final corporateRepresentative = jsonMap(corporateClient['repr']);
    final provider = jsonMap(json['provider']);
    final receiver = jsonMap(json['receiver']);
    final providerRequirements = jsonMap(json['provider_requirements']);
    return OrderModel(
      id: jsonInt(json['id']),
      title:
          firstNonEmpty([
            json['title'],
            json['name'],
            'Заказ №${jsonInt(json['id'])}',
          ])!,
      statusCode:
          firstNonEmpty([
            statusInfo['key'],
            statusUi['step_key'],
            statusInfo['code'],
            statusUi['code'],
            json['status_code'],
            rawStatus,
          ]) ??
          '',
      statusName:
          firstNonEmpty([
            statusInfo['label'],
            statusUi['display_name'],
            statusUi['title'],
            json['status_name'],
            json['status_display'],
          ]) ??
          '',
      service: ServiceBrief.fromJson(json['service']),
      price: firstNonEmpty([
        json['real_price'],
        json['predicted_price'],
        json['price'],
        json['amount'],
      ]),
      quantity: firstNonEmpty([json['quantity']]) ?? '1',
      requestedDurationValue: firstNonEmpty([json['requested_duration_value']]),
      requestedDurationUnit: jsonString(json['requested_duration_unit']),
      client: client.isEmpty ? null : OrderParty.fromJson(client),
      createdBy: createdBy.isEmpty ? null : OrderParty.fromJson(createdBy),
      corporateClientTitle: firstNonEmpty([
        corporateClient['title'],
        corporateClient['legal_name'],
        corporateClient['name'],
      ]),
      corporateRepresentative:
          corporateRepresentative.isEmpty
              ? null
              : OrderParty.fromJson(corporateRepresentative),
      receiver: receiver.isEmpty ? null : OrderParty.fromJson(receiver),
      provider: provider.isEmpty ? null : OrderParty.fromJson(provider),
      addressStart: jsonString(json['address_start']),
      addressFinish: jsonString(
        json['address_finish_predicted'] ?? json['address_finish'],
      ),
      locationStart: _pointOrNull(json['location_start']),
      locationFinish: _pointOrNull(json['location_finish_predicted']),
      locationStartReal: _pointOrNull(json['location_start_real']),
      locationFinishReal: _pointOrNull(json['location_finish_real']),
      locationType: jsonString(json['location_type']),
      locationIsApproximate: jsonBool(json['location_is_approximate']),
      actions: [
        for (final item in jsonList(
          json['available_actions'] ?? json['actions'],
        ))
          if (_isAvailableOrderAction(item))
            OrderAction.fromJson(jsonMap(item)),
      ],
      createdAt: jsonDate(json['time_created'] ?? json['created_at']),
      updatedAt: jsonDate(
        json['updated_at'] ?? json['time_placed'] ?? json['time_created'],
      ),
      asap: jsonBool(json['asap']),
      timeStart: jsonDate(
        json['time_start'] ??
            json['time_start_predicted'] ??
            json['time_placed'],
      ),
      timeFinishPlaced: jsonDate(json['time_finish_placed']),
      timeFinishPredicted: jsonDate(json['time_finish_predicted']),
      timeFinishReal: jsonDate(json['time_finish_real']),
      ratingState: jsonMap(json['rating_state']),
      paymentState: jsonMap(json['payment_state']),
      providerRequirementsInherited: [
        for (final item in jsonList(providerRequirements['inherited']))
          ProviderRequirementItem.fromJson(item),
      ],
      providerRequirementsEffective: [
        for (final item in jsonList(providerRequirements['effective']))
          ProviderRequirementItem.fromJson(item),
      ],
      providerRequirementsDelta: [
        for (final item in jsonList(providerRequirements['delta']))
          ProviderRequirementItem.fromJson(item),
      ],
      raw: json,
    );
  }

  final int id;
  final String title;
  final String statusCode;
  final String statusName;
  final ServiceBrief service;
  final String? price;
  final String quantity;
  final String? requestedDurationValue;
  final String requestedDurationUnit;
  final OrderParty? client;
  final OrderParty? createdBy;
  final String? corporateClientTitle;
  final OrderParty? corporateRepresentative;
  final OrderParty? receiver;
  final OrderParty? provider;
  final String addressStart;
  final String addressFinish;
  final GeoPoint? locationStart;
  final GeoPoint? locationFinish;
  final GeoPoint? locationStartReal;
  final GeoPoint? locationFinishReal;
  final String locationType;
  final bool locationIsApproximate;
  final List<OrderAction> actions;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final bool asap;
  final DateTime? timeStart;
  final DateTime? timeFinishPlaced;
  final DateTime? timeFinishPredicted;
  final DateTime? timeFinishReal;
  final Map<String, dynamic> ratingState;
  final Map<String, dynamic> paymentState;
  final List<ProviderRequirementItem> providerRequirementsInherited;
  final List<ProviderRequirementItem> providerRequirementsEffective;
  final List<ProviderRequirementItem> providerRequirementsDelta;
  final Map<String, dynamic> raw;

  bool get isFinished {
    final status = statusCode.toUpperCase();
    final numeric = jsonInt(raw['status']);
    return const {'DONE', 'CLOSED', 'CANCELLED'}.contains(status) ||
        const {241, 249, 251}.contains(numeric);
  }

  Map<String, dynamic> get activeOrderConcurrency =>
      jsonMap(jsonMap(raw['policy'])['active_order_concurrency']);

  bool get serviceAllowsMultipleActiveOrders =>
      activeOrderConcurrency['service_allows_multiple'] == true;

  bool get usesExclusiveActiveOrderShell =>
      isProviderActive && !serviceAllowsMultipleActiveOrders;

  bool get isProviderActive {
    final status = statusCode.toUpperCase();
    final numeric = jsonInt(raw['status']);
    return const {
          'PRE_START',
          'PROCESS',
          'PRE_FORCEMAJEUR',
          'FORCEMAJEUR',
          'PRE_FORCEMAJEUER',
          'FORCEMAJEUER',
        }.contains(status) ||
        const {222, 231, 238, 239}.contains(numeric);
  }

  DateTime? get plannedStart => timeStart;

  DateTime? get plannedFinish => timeFinishPredicted ?? timeFinishPlaced;

  bool get hasRequestedDuration =>
      requestedDurationValue?.isNotEmpty == true &&
      requestedDurationUnit.isNotEmpty;

  String get requestedDurationLabel {
    if (!hasRequestedDuration) return '';
    final contract = service.orderDuration;
    final unitLabel =
        contract != null && contract.unit == requestedDurationUnit
            ? contract.unitLabel
            : requestedDurationUnit;
    return '${requestedDurationValue!} $unitLabel'.trim();
  }

  bool get hasMapPoints =>
      locationStart != null ||
      locationFinish != null ||
      locationStartReal != null ||
      locationFinishReal != null;

  int get ticketId => jsonInt(
    raw['ticket_id'] ??
        raw['ticket_status_id'] ??
        jsonMap(raw['ticket_status'])['id'],
  );

  bool get hasDynamicLocation => locationType == '1';

  bool get isLocationSharingActive {
    final status = statusCode.toUpperCase();
    final numeric = jsonInt(raw['status']);
    return const {
          'PRE_START',
          'PROCESS',
          'PRE_FORCEMAJEUR',
          'FORCEMAJEUR',
          'PRE_FORCEMAJEUER',
          'FORCEMAJEUER',
        }.contains(status) ||
        const {222, 231, 238, 239}.contains(numeric);
  }

  bool get isPreStart {
    final status = statusCode.toUpperCase();
    final numeric = jsonInt(raw['status']);
    return status == 'PRE_START' || numeric == 222;
  }

  OrderLocationParty? locationPartyForUser(int userId, String username) {
    if (_partyMatches(provider, userId, username)) {
      return OrderLocationParty.provider;
    }
    if (hasDistinctReceiver && _partyMatches(receiver, userId, username)) {
      return OrderLocationParty.receiver;
    }
    if (_partyMatches(createdBy, userId, username) ||
        _partyMatches(client, userId, username) ||
        _partyMatches(corporateRepresentative, userId, username)) {
      return OrderLocationParty.client;
    }
    return null;
  }

  OrderParty? partyForLocationRole(OrderLocationParty party) {
    return switch (party) {
      OrderLocationParty.provider => provider,
      OrderLocationParty.receiver => receiver,
      OrderLocationParty.client =>
        createdBy ?? client ?? corporateRepresentative,
    };
  }

  bool acceptsLiveLocation(LiveOrderLocation location) {
    if (location.orderId != id || location.isExpired) return false;
    final expected = partyForLocationRole(location.party);
    if (expected == null) return false;
    if (location.senderUserId > 0 && expected.id > 0) {
      return location.senderUserId == expected.id;
    }
    final expectedUid = expected.username?.trim().toLowerCase() ?? '';
    return expectedUid.isNotEmpty &&
        expectedUid == location.senderUid.trim().toLowerCase();
  }

  OrderLocationPrecision locationPrecisionAt(
    MobileOrderLocationConfig config, {
    DateTime? now,
  }) {
    if (!isPreStart || asap || timeStart == null) {
      return OrderLocationPrecision.precise;
    }
    final checkedAt = now ?? DateTime.now();
    final preciseFrom = timeStart!.subtract(
      Duration(seconds: config.preciseBeforeStartSeconds),
    );
    return checkedAt.isBefore(preciseFrom)
        ? OrderLocationPrecision.approximate
        : OrderLocationPrecision.precise;
  }

  bool get canRate => ratingState['can_rate'] == true;

  List<OrderRatingOption> get ratingOptions => [
    for (final item in jsonList(ratingState['options']))
      OrderRatingOption.fromJson(jsonMap(item)),
  ];
  bool get canPay => paymentState['can_pay'] == true;

  Map<String, dynamic> get customerAction =>
      jsonMap(paymentState['customer_action']);

  bool get requiresCardBinding {
    final action = customerAction;
    return action['required'] == true &&
        jsonString(action['code']) == 'bind_card' &&
        jsonString(action['target']) == 'client';
  }

  bool isClientUser(int userId, String username) =>
      _partyMatches(client, userId, username);

  bool get hasDistinctReceiver =>
      receiver != null && receiver!.id != 0 && receiver!.id != client?.id;
}

bool _partyMatches(OrderParty? party, int userId, String username) {
  if (party == null) return false;
  if (party.id > 0 && party.id == userId) return true;
  final expected = party.username?.trim().toLowerCase() ?? '';
  return expected.isNotEmpty && expected == username.trim().toLowerCase();
}

class OrderEventAuthor {
  const OrderEventAuthor({
    required this.id,
    required this.displayName,
    required this.username,
  });

  factory OrderEventAuthor.fromJson(Object? value) {
    final json = jsonMap(value);
    return OrderEventAuthor(
      id: jsonInt(json['id']),
      displayName: jsonString(json['display_name']),
      username: jsonString(json['username']),
    );
  }

  final int id;
  final String displayName;
  final String username;

  String get label =>
      firstNonEmpty([
        displayName,
        username,
        id == 0 ? null : 'Пользователь №$id',
      ]) ??
      'Пользователь';
}

class OrderEvent {
  const OrderEvent({
    required this.id,
    required this.date,
    required this.body,
    required this.author,
  });

  factory OrderEvent.fromJson(Map<String, dynamic> json) {
    final author = jsonMap(json['author']);
    return OrderEvent(
      id: jsonInt(json['id']),
      date: jsonDate(json['date']),
      body: jsonString(json['body']),
      author: author.isEmpty ? null : OrderEventAuthor.fromJson(author),
    );
  }

  final int id;
  final DateTime? date;
  final String body;
  final OrderEventAuthor? author;
}

class CreateOrderDraft {
  const CreateOrderDraft({
    required this.serviceId,
    required this.title,
    required this.addressStart,
    required this.addressFinish,
    this.serviceCategoryId,
    this.corpClientId,
    this.providerId,
    this.resourceId,
    this.locationStart,
    this.locationFinish,
    this.timeStart,
    this.timeFinishPlaced,
    this.quantity = '1',
    this.requestedDurationValue,
    this.requestedDurationUnit,
    this.providerRequirementIds = const [],
    this.note = '',
    this.customFields = const {},
    this.executionStages,
    this.locationIsApproximate = false,
    this.draft = false,
  });

  final int serviceId;
  final int? serviceCategoryId;
  final int? corpClientId;
  final int? providerId;
  final int? resourceId;
  final String title;
  final String addressStart;
  final String addressFinish;
  final GeoPoint? locationStart;
  final GeoPoint? locationFinish;
  final DateTime? timeStart;
  final DateTime? timeFinishPlaced;
  final String quantity;
  final String? requestedDurationValue;
  final String? requestedDurationUnit;
  final List<String> providerRequirementIds;
  final String note;
  final Map<String, dynamic> customFields;
  final List<OrderExecutionInitialStageDraft>? executionStages;
  final bool locationIsApproximate;
  final bool draft;

  Map<String, dynamic> toJson() => {
    'service_id': serviceId,
    if (serviceCategoryId != null) 'service_category_id': serviceCategoryId,
    if (corpClientId != null) 'corp_client_id': corpClientId,
    if (providerId != null) 'provider_id': providerId,
    if (resourceId != null) 'resource_id': resourceId,
    'title': title,
    'quantity': quantity,
    if (requestedDurationValue?.isNotEmpty == true)
      'requested_duration_value': requestedDurationValue,
    if (requestedDurationUnit?.isNotEmpty == true)
      'requested_duration_unit': requestedDurationUnit,
    if (providerRequirementIds.isNotEmpty)
      'provider_requirements': providerRequirementIds,
    'address_start': addressStart,
    'address_finish_predicted': addressFinish,
    'location_is_approximate': locationIsApproximate,
    if (!locationIsApproximate && locationStart != null)
      'location_start': locationStart!.toJson(),
    if (!locationIsApproximate && locationFinish != null)
      'location_finish_predicted': locationFinish!.toJson(),
    if (timeStart != null) 'time_start': timeStart!.toUtc().toIso8601String(),
    if (timeFinishPlaced != null)
      'time_finish_placed': timeFinishPlaced!.toUtc().toIso8601String(),
    if (note.isNotEmpty) 'note': note,
    if (customFields.isNotEmpty) 'custom_fields': customFields,
    if (executionStages != null)
      'execution_stages': [
        for (final stage in executionStages!) stage.toJson(),
      ],
    'creation_mode': draft ? 'draft' : 'place',
  };
}

GeoPoint? _pointOrNull(Object? source) {
  if (source == null || source == '') return null;
  if (source is Map && source.isEmpty) return null;
  final point = GeoPoint.fromJson(source);
  if (point.latitude == 0 && point.longitude == 0) return null;
  return point;
}

class CorporateClientOption {
  const CorporateClientOption({required this.id, required this.title});

  factory CorporateClientOption.fromJson(Map<String, dynamic> json) =>
      CorporateClientOption(
        id: jsonInt(json['id']),
        title:
            firstNonEmpty([json['title'], json['legal_name'], json['name']]) ??
            '',
      );

  final int id;
  final String title;
}

class OrderCategoryOption {
  const OrderCategoryOption({
    required this.id,
    required this.title,
    this.allowApproximateLocation = false,
  });

  factory OrderCategoryOption.fromJson(Map<String, dynamic> json) =>
      OrderCategoryOption(
        id: jsonInt(json['id']),
        title:
            firstNonEmpty([json['title'], json['caption'], json['name']]) ?? '',
        allowApproximateLocation: jsonBool(json['allow_approximate_location']),
      );

  final int id;
  final String title;
  final bool allowApproximateLocation;
}

class OrderFormError {
  const OrderFormError({required this.field, required this.message});

  factory OrderFormError.fromJson(Map<String, dynamic> json) => OrderFormError(
    field: jsonString(json['field']),
    message: jsonString(json['message']),
  );

  final String field;
  final String message;
}

class OrderProviderOption {
  const OrderProviderOption({
    required this.id,
    required this.title,
    required this.serviceId,
    required this.isPreferred,
    this.resourceId,
    this.preferencePosition,
  });

  factory OrderProviderOption.fromJson(Map<String, dynamic> json) {
    final rawPreferencePosition = json['preference_position'];
    return OrderProviderOption(
      id: jsonInt(json['id']),
      title: firstNonEmpty([json['title'], json['display_name']]) ?? '',
      serviceId: jsonInt(json['service_id']),
      resourceId: _nullableId(json['resource_id']),
      isPreferred: jsonBool(json['is_preferred']),
      preferencePosition:
          rawPreferencePosition == null ? null : jsonInt(rawPreferencePosition),
    );
  }

  final int id;
  final String title;
  final int serviceId;
  final int? resourceId;
  final bool isPreferred;
  final int? preferencePosition;
}

class OrderCreationOptions {
  const OrderCreationOptions({
    required this.personalAvailable,
    required this.personalReason,
    required this.personalRole,
    required this.personalProfileExists,
    required this.personalCanActivateLocally,
    required this.personalAccountUrl,
    required this.corporateEnabled,
    required this.corporateClients,
    required this.selectedCorpClientId,
    required this.selectedCategoryId,
    required this.selectedServiceId,
    required this.selectedProviderId,
    required this.selectedResourceId,
    required this.categories,
    required this.services,
    required this.providers,
    required this.providerRequirements,
    required this.execution,
    required this.errors,
  });

  factory OrderCreationOptions.fromJson(Map<String, dynamic> json) {
    final contexts = jsonMap(json['contexts']);
    final personal = jsonMap(contexts['personal']);
    final corporate = jsonMap(contexts['corporate']);
    final selected = jsonMap(json['selected']);
    final providers = _orderedProviderOptions([
      for (final item in jsonList(json['providers']))
        OrderProviderOption.fromJson(jsonMap(item)),
    ]);
    return OrderCreationOptions(
      personalAvailable: jsonBool(personal['available']),
      personalReason: jsonString(personal['reason']),
      personalRole: jsonBool(personal['role']),
      personalProfileExists: jsonBool(personal['profile_exists']),
      personalCanActivateLocally: jsonBool(personal['can_activate_locally']),
      personalAccountUrl: jsonString(personal['account_url']),
      corporateEnabled: jsonBool(corporate['enabled']),
      corporateClients: [
        for (final item in jsonList(corporate['clients']))
          CorporateClientOption.fromJson(jsonMap(item)),
      ],
      selectedCorpClientId: _nullableId(selected['corp_client_id']),
      selectedCategoryId: _nullableId(selected['service_category_id']),
      selectedServiceId: _nullableId(selected['service_id']),
      selectedProviderId: _nullableId(selected['provider_id']),
      selectedResourceId: _nullableId(selected['resource_id']),
      categories: [
        for (final item in jsonList(json['categories']))
          OrderCategoryOption.fromJson(jsonMap(item)),
      ],
      services: [
        for (final item in jsonList(json['services']))
          ServiceBrief.fromJson(item),
      ],
      providers: providers,
      providerRequirements: [
        for (final item in jsonList(json['provider_requirements']))
          ProviderRequirementItem.fromJson(item),
      ],
      execution: OrderExecutionCreationOptions.fromJson(
        jsonMap(json['execution']),
      ),
      errors: [
        for (final item in jsonList(json['errors']))
          OrderFormError.fromJson(jsonMap(item)),
      ],
    );
  }

  final bool personalAvailable;
  final String personalReason;
  final bool personalRole;
  final bool personalProfileExists;
  final bool personalCanActivateLocally;
  final String personalAccountUrl;
  final bool corporateEnabled;
  final List<CorporateClientOption> corporateClients;
  final int? selectedCorpClientId;
  final int? selectedCategoryId;
  final int? selectedServiceId;
  final int? selectedProviderId;
  final int? selectedResourceId;
  final List<OrderCategoryOption> categories;
  final List<ServiceBrief> services;
  final List<OrderProviderOption> providers;
  final List<ProviderRequirementItem> providerRequirements;
  final OrderExecutionCreationOptions execution;
  final List<OrderFormError> errors;
}

List<OrderProviderOption> _orderedProviderOptions(
  List<OrderProviderOption> providers,
) {
  final indexed = providers.indexed.toList();
  indexed.sort((left, right) {
    final leftProvider = left.$2;
    final rightProvider = right.$2;
    final preferredComparison = (leftProvider.isPreferred ? 0 : 1).compareTo(
      rightProvider.isPreferred ? 0 : 1,
    );
    if (preferredComparison != 0) return preferredComparison;

    if (leftProvider.isPreferred && rightProvider.isPreferred) {
      final positionComparison = (leftProvider.preferencePosition ?? 1 << 30)
          .compareTo(rightProvider.preferencePosition ?? 1 << 30);
      if (positionComparison != 0) return positionComparison;
    }

    return left.$1.compareTo(right.$1);
  });
  return [for (final item in indexed) item.$2];
}

int? _nullableId(Object? value) {
  final id = jsonInt(value);
  return id == 0 ? null : id;
}
