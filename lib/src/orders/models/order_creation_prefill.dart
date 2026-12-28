import 'package:sharix_mobile/src/location/models/address_models.dart';

class CreateOrderPrefill {
  const CreateOrderPrefill({
    this.categoryId,
    this.serviceId,
    this.providerId,
    this.resourceId,
    this.addressStart = '',
    this.locationStart,
    this.addressFinish = '',
    this.locationFinish,
    this.timeStart,
    this.timeFinishPlaced,
  });

  final int? categoryId;
  final int? serviceId;
  final int? providerId;
  final int? resourceId;
  final String addressStart;
  final AddressPoint? locationStart;
  final String addressFinish;
  final AddressPoint? locationFinish;
  final DateTime? timeStart;
  final DateTime? timeFinishPlaced;

  bool get hasCategory => categoryId != null;
  bool get hasService => serviceId != null;
  bool get hasProvider => providerId != null;
  bool get hasResource => resourceId != null;
  bool get hasStart => addressStart.trim().isNotEmpty || locationStart != null;
  bool get hasFinish =>
      addressFinish.trim().isNotEmpty || locationFinish != null;
  bool get hasTimeStart => timeStart != null;
  bool get hasTimeFinish => timeFinishPlaced != null;

  bool get categoryLocked => hasCategory || hasService || hasProvider;
  bool get serviceLocked => hasService || hasProvider;
  bool get providerLocked => hasProvider;
  bool get startLocked => hasStart;
  bool get finishLocked => hasFinish;
  bool get scheduleModeLocked => hasTimeStart || hasTimeFinish;
  bool get startTimeLocked => hasTimeStart;
  bool get finishTimeLocked => hasTimeFinish;

  bool get hasAnyValue =>
      hasCategory ||
      hasService ||
      hasProvider ||
      hasResource ||
      hasStart ||
      hasFinish ||
      hasTimeStart ||
      hasTimeFinish;
}
