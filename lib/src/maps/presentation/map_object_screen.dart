import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sharix_mobile/src/auth/data/session_controller.dart';
import 'package:sharix_mobile/src/core/providers/core_providers.dart';
import 'package:sharix_mobile/src/maps/data/map_models.dart';

class MapObjectScreen extends ConsumerWidget {
  const MapObjectScreen({super.key, required this.object});

  final MapObject object;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(buildProfileProvider);
    final bootstrap = ref.watch(sessionControllerProvider).value?.bootstrap;
    final customerPart =
        profile.application.topology.supportsCustomer &&
        profile.features.customer &&
        (bootstrap?.canUseCustomer ?? false);
    final providerPart =
        profile.application.topology.supportsProvider &&
        profile.features.provider &&
        (bootstrap?.canUseProvider ?? false);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      object.isResource
                          ? Icons.inventory_2_outlined
                          : Icons.location_on_outlined,
                      size: 34,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            object.title,
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          if (object.subtitle.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(object.subtitle),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
                if (object.address.isNotEmpty) ...[
                  const Divider(height: 28),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.place_outlined, size: 20),
                      const SizedBox(width: 8),
                      Expanded(child: Text(object.address)),
                    ],
                  ),
                ],
                if (object.description.isNotEmpty) ...[
                  const Divider(height: 28),
                  Text(object.description),
                ],
              ],
            ),
          ),
        ),
        if (customerPart && object.orderOptions.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text('Создать заказ', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          for (final option in object.orderOptions)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: FilledButton.icon(
                onPressed: () => _openOrder(context, option.prefill),
                icon: const Icon(Icons.add_shopping_cart_outlined),
                label: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    option.subtitle.isEmpty
                        ? option.title
                        : '${option.title}\n${option.subtitle}',
                  ),
                ),
              ),
            ),
        ],
        if (providerPart && object.createOffer.available) ...[
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () => _openOffer(context, object.createOffer.prefill),
            icon: const Icon(Icons.add_business_outlined),
            label: const Text('Разместить предложение'),
          ),
        ],
      ],
    );
  }

  void _openOrder(BuildContext context, MapOrderPrefill prefill) {
    final query = <String, String>{
      if (prefill.categoryId != null) 'category': '${prefill.categoryId}',
      if (prefill.serviceId != null) 'service': '${prefill.serviceId}',
      if (prefill.providerId != null) 'provider': '${prefill.providerId}',
      if (prefill.resourceId != null) 'resource': '${prefill.resourceId}',
      if (prefill.addressStart.isNotEmpty)
        'address_start': prefill.addressStart,
      if (prefill.locationStart != null)
        'latitude': '${prefill.locationStart!.latitude}',
      if (prefill.locationStart != null)
        'longitude': '${prefill.locationStart!.longitude}',
      if (prefill.addressFinish.isNotEmpty)
        'address_finish': prefill.addressFinish,
      if (prefill.locationFinish != null)
        'finish_latitude': '${prefill.locationFinish!.latitude}',
      if (prefill.locationFinish != null)
        'finish_longitude': '${prefill.locationFinish!.longitude}',
    };
    context.push(Uri(path: '/order/new', queryParameters: query).toString());
  }

  void _openOffer(BuildContext context, MapOfferPrefill prefill) {
    final query = <String, String>{
      if (prefill.serviceId != null) 'service': '${prefill.serviceId}',
      if (prefill.resourceId != null) 'resource': '${prefill.resourceId}',
      if (prefill.companyId != null) 'company': '${prefill.companyId}',
      if (prefill.address.isNotEmpty) 'address': prefill.address,
      if (prefill.location != null) 'latitude': '${prefill.location!.latitude}',
      if (prefill.location != null)
        'longitude': '${prefill.location!.longitude}',
    };
    context.push(Uri(path: '/provider/new', queryParameters: query).toString());
  }
}
