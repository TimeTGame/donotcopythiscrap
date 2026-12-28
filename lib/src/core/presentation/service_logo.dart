import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sharix_mobile/src/core/providers/core_providers.dart';
import 'package:sharix_mobile/src/core/runtime/runtime_config_controller.dart';

class ServiceLogo extends ConsumerWidget {
  const ServiceLogo({super.key, this.size = 72, this.borderRadius = 18});

  final double size;
  final double borderRadius;

  Widget _fallback(BuildContext context) => Icon(
    Icons.hub_outlined,
    size: size * 0.58,
    color: Theme.of(context).colorScheme.primary,
  );

  Widget _bundledOrFallback(BuildContext context, {required bool remoteDemo}) =>
      remoteDemo
          ? _fallback(context)
          : Image.asset(
            'assets/images/generated_service_logo.png',
            fit: BoxFit.contain,
            errorBuilder: (_, __, ___) => _fallback(context),
          );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final runtime = ref.watch(runtimeConfigControllerProvider).value;
    final remoteDemo = ref.watch(buildProfileProvider).development.remoteDemo;
    final path = runtime?.logoPath ?? '';
    final logoUrl = runtime?.manifest?.logoUrl ?? '';
    final fallback = () => _bundledOrFallback(context, remoteDemo: remoteDemo);
    final image =
        path.isNotEmpty && File(path).existsSync()
            ? Image.file(
              File(path),
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) => fallback(),
            )
            : logoUrl.isNotEmpty
            ? Image.network(
              logoUrl,
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) => fallback(),
            )
            : fallback();
    return SizedBox.square(
      dimension: size,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(borderRadius),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(borderRadius),
          child: Padding(padding: EdgeInsets.all(size * 0.1), child: image),
        ),
      ),
    );
  }
}
