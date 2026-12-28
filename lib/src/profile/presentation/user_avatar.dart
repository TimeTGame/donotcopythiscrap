import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sharix_mobile/src/core/providers/core_providers.dart';
import 'package:sharix_mobile/src/profile/data/avatar_controller.dart';

class UserAvatar extends ConsumerWidget {
  const UserAvatar({
    super.key,
    required this.displayName,
    required this.username,
    this.radius = 28,
    this.onTap,
    this.busy = false,
  });

  final String displayName;
  final String username;
  final double radius;
  final VoidCallback? onTap;
  final bool busy;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final identity = (
      server: ref.watch(apiClientProvider).baseUrl,
      username: username.trim().toLowerCase(),
    );
    final avatar = ref.watch(userAvatarProvider(identity)).asData?.value;
    final image = avatar == null ? null : MemoryImage(avatar);
    final initial =
        displayName.trim().isEmpty ? '?' : displayName.characters.first;

    final circle = Stack(
      alignment: Alignment.center,
      clipBehavior: Clip.none,
      children: [
        CircleAvatar(
          radius: radius,
          backgroundImage: image,
          child: image == null ? Text(initial) : null,
        ),
        if (busy)
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: Theme.of(
                  context,
                ).colorScheme.surface.withValues(alpha: .66),
                shape: BoxShape.circle,
              ),
              child: const Center(
                child: SizedBox.square(
                  dimension: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            ),
          ),
        if (onTap != null && !busy)
          Positioned(
            right: -2,
            bottom: -2,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primaryContainer,
                shape: BoxShape.circle,
                border: Border.all(
                  color: Theme.of(context).colorScheme.surface,
                  width: 2,
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: Icon(
                  Icons.photo_camera_outlined,
                  size: radius < 32 ? 14 : 16,
                ),
              ),
            ),
          ),
      ],
    );

    if (onTap == null) return circle;
    return Semantics(
      button: true,
      child: InkResponse(
        onTap: busy ? null : onTap,
        radius: radius + 12,
        customBorder: const CircleBorder(),
        child: circle,
      ),
    );
  }
}
