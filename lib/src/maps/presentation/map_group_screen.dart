import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:sharix_mobile/src/maps/data/map_models.dart';

class MapGroupScreen extends StatelessWidget {
  const MapGroupScreen({super.key, required this.group});

  final MapObjectGroup group;

  @override
  Widget build(BuildContext context) => ListView.separated(
    padding: const EdgeInsets.all(16),
    itemCount: group.objects.length,
    separatorBuilder: (_, __) => const SizedBox(height: 8),
    itemBuilder: (context, index) {
      final item = group.objects[index];
      return Card(
        child: ListTile(
          leading: Icon(
            item.isResource
                ? Icons.inventory_2_outlined
                : Icons.location_on_outlined,
          ),
          title: Text(item.title),
          subtitle: Text(
            [
              item.subtitle,
              item.address,
            ].where((value) => value.isNotEmpty).join('\n'),
          ),
          isThreeLine: item.subtitle.isNotEmpty && item.address.isNotEmpty,
          trailing: const Icon(Icons.chevron_right),
          onTap: () => context.push('/map/object', extra: item),
        ),
      );
    },
  );
}
